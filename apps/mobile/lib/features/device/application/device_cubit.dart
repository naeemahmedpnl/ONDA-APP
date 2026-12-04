import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/logging/sync_logger.dart';
import '../../../data/api/api_client.dart';
import '../../../data/db/app_database.dart';
import '../../../data/secure/secure_store.dart';
import '../../sync/sync_engine.dart';
import '../../sync/time_correction.dart';
import '../data/sim_transport.dart';
import '../domain/messages.dart';
import '../domain/proof.dart';
import '../domain/transport.dart';
import 'device_state.dart';

export 'device_state.dart';

/// Timings of the connection state machine (§6.4); shortened in tests.
class DeviceTimings {
  const DeviceTimings({
    this.reconnectBase = const Duration(seconds: 3),
    this.reconnectMax = const Duration(seconds: 15),
    this.fastRetryWindow = const Duration(seconds: 60),
    this.pingInterval = const Duration(seconds: 10),
    this.linkLostAfter = const Duration(seconds: 30),
    this.handshakeTimeout = const Duration(seconds: 10),
    this.scanTimeout = const Duration(seconds: 10),
    this.registerTimeout = const Duration(seconds: 5),
  });

  final Duration reconnectBase;
  final Duration reconnectMax;

  /// Retry every [reconnectBase] for this long after losing the link, then
  /// back off (×2) to [reconnectMax]. Keeps "back in range → reconnect within
  /// 5 s" (§2 step 3) true for typical out-of-range periods.
  final Duration fastRetryWindow;
  final Duration pingInterval;

  /// No PONG (or any frame) for this long = link lost → outOfRange.
  final Duration linkLostAfter;
  final Duration handshakeTimeout;
  final Duration scanTimeout;
  final Duration registerTimeout;
}

/// Owns the link to the wearable and runs the connection state machine
/// (CLAUDE.md §6.4):
///
/// `notPaired → scanning → pairing → linked → connecting → connected ⇄ syncing
///  → outOfRange → reconnecting → connected`
///
/// On every (re)connect: ADVERT (epoch check) → CHALLENGE → HELLO(proof) →
/// HELLO_OK → clock offset (§6.5) → TIME_SET → REQ_SINCE(lastAckedSeq, epoch).
/// EVENT / SYNC_DONE are handed to the [SyncEngine], which decides what to ACK.
class DeviceCubit extends Cubit<DeviceState> {
  DeviceCubit({
    required this._transport,
    required this._secure,
    required this._db,
    required this._engine,
    required this._time,
    required this._api,
    required this._log,
    SimTransport? demoTransport,
    this.timings = const DeviceTimings(),
  }) : _demo = demoTransport,
       super(const DeviceState()) {
    _progressSub = _engine.progress.listen(_onProgress);
  }

  final DeviceTransport _transport;
  final SimTransport? _demo;
  final SecureStore _secure;
  final AppDatabase _db;
  final SyncEngine _engine;
  final TimeCorrection _time;
  final ApiClient _api;
  final SyncLogger _log;
  final DeviceTimings timings;

  static final _hms = DateFormat('HH:mm:ss');

  _LinkSession? _session;
  StreamSubscription<SyncProgress>? _progressSub;
  StreamSubscription<DeviceStateRow?>? _rowSub;
  Timer? _reconnectTimer;
  DateTime? _lostAt;
  int _attempt = 0;
  bool _foreground = true;
  bool _busy = false; // a connect / pair attempt is running
  bool _disposed = false;

  /// The in-process simulated wearable (for "Try a demo moment").
  VirtualWearableSim? get demoWearable => _demo?.sim;

  DeviceTransport _transportFor(String deviceId) =>
      (_demo != null && deviceId == _demo.sim.deviceId) ? _demo : _transport;

  // ===========================================================================
  // Public API
  // ===========================================================================

  /// Loads the stored bond and, if there is one, starts connecting.
  Future<void> start() async {
    final bond = await _secure.bond;
    if (bond == null) {
      _emit(const DeviceState());
      return;
    }
    _emit(
      state.copyWith(status: ConnectionStatus.linked, deviceId: bond.deviceId),
    );
    await _loadDevice(bond.deviceId, registerIfNeeded: true);
    unawaited(_connect(initial: true));
  }

  /// Screen 6 → 7: scan → PAIR_REQUEST → PAIR_OK → store bond → POST /devices,
  /// then the normal HELLO handshake. Returns true when connected.
  ///
  /// [participantId] defaults to the stored pseudonymous id, so the wearable
  /// (and its panel log) never holds the real participant id.
  Future<bool> scanAndPair([String? participantId]) =>
      _pairWith(_transport, participantId);

  /// "Skip to demo": pair with the in-process simulated wearable instead.
  Future<bool> pairDemoDevice([String? participantId]) {
    final demo = _demo;
    if (demo == null) return Future.value(false);
    return _pairWith(demo, participantId);
  }

  /// "Reconnect" button / app back in foreground: try right now.
  Future<void> reconnectNow() async {
    if (!state.isPaired || state.isConnected || _busy) return;
    _reconnectTimer?.cancel();
    _attempt = 0;
    _lostAt = clock.now();
    await _connect();
  }

  /// "Sync now": REQ_SINCE(lastAckedSeq, epoch).
  Future<void> syncNow() async {
    if (!state.isConnected || _session == null) return;
    await _engine.requestSince(expected: state.bufferCount ?? 0);
  }

  /// "Try a demo moment": creates one simulated event and returns its id once
  /// it is stored (the MomentNoticed is emitted as for a real one).
  ///
  /// When bonded to the demo wearable it goes through the full link (EVENT →
  /// save → ACK); otherwise the simulated wearable mints an event that is
  /// stored directly, so a real link is never disturbed.
  Future<String?> triggerDemoMoment() async {
    final demo = _demo;
    if (demo == null) return null;
    final sim = demo.sim;
    final viaLink = state.isDemo && state.isConnected && sim.phoneLinked;
    if (viaLink) {
      final e = sim.simulateChange();
      if (e == null) return null; // demo wearable buffer full
      // Wait (bounded) until the engine has committed it.
      for (var i = 0; i < 250; i++) {
        if (await _db.eventsDao.byId(e.eventId) != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return e.eventId;
    }
    final e = sim.mintDemoEvent();
    _log.info('demo moment (simulated wearable ${sim.deviceId})');
    await _engine.ingestDemoEvent(e, deviceId: sim.deviceId);
    return e.eventId;
  }

  /// Reconnect only while the app is in the foreground (§6.4; background
  /// reconnection on a real device is out of scope, §12).
  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (!foreground) {
      _reconnectTimer?.cancel();
      _emit(state.copyWith(clearNextRetry: true));
    } else if (state.isPaired && !state.isConnected) {
      unawaited(reconnectNow());
    }
  }

  void setAutoSync(bool value) => _emit(state.copyWith(autoSync: value));

  void clearError() => _emit(state.copyWith(clearError: true));

  /// Account deleted: drop the link and go back to notPaired. (The bond
  /// itself is removed from secure storage by the privacy repository.)
  Future<void> forget() async {
    _reconnectTimer?.cancel();
    await _closeSession(reconnect: false);
    await _rowSub?.cancel();
    _rowSub = null;
    _emit(DeviceState(autoSync: state.autoSync));
  }

  // ===========================================================================
  // Pairing and connecting
  // ===========================================================================

  Future<bool> _pairWith(
    DeviceTransport transport,
    String? participantId,
  ) async {
    if (_busy) return false;
    _busy = true;
    _reconnectTimer?.cancel();
    await _closeSession(reconnect: false);
    final pid =
        participantId ??
        await _secure.pseudoId ??
        await _secure.participantId ??
        'demo-participant';
    _emit(
      DeviceState(
        status: ConnectionStatus.scanning,
        isDemo: identical(transport, _demo),
        autoSync: state.autoSync,
      ),
    );
    _log.info('scanning for a wearable…');
    try {
      final DeviceAdvert advert;
      try {
        advert = await transport
            .scan(timeout: timings.scanTimeout)
            .first
            .timeout(timings.scanTimeout);
      } on Object catch (e) {
        _log.warning('scan failed: $e');
        _emit(
          state.copyWith(
            status: ConnectionStatus.notPaired,
            error: const DeviceError(
              DeviceErrorKind.scanFailed,
              'No wearable found',
            ),
          ),
        );
        return false;
      }
      _log.info('found ${advert.name} · ${advert.deviceId}');
      _emit(
        state.copyWith(
          status: ConnectionStatus.pairing,
          foundAdvert: advert,
          deviceId: advert.deviceId,
          deviceName: advert.name,
          firmware: advert.firmware,
        ),
      );
      final DeviceLink link;
      try {
        link = await transport.connect(advert.deviceId);
      } on Object catch (e) {
        _log.warning('connect failed: $e');
        _emit(
          state.copyWith(
            status: ConnectionStatus.notPaired,
            error: DeviceError(
              DeviceErrorKind.pairFailed,
              'Couldn\'t connect ($e)',
            ),
          ),
        );
        return false;
      }
      final session = _startSession(link, advert.deviceId);
      try {
        await _handshake(session, pairAs: pid);
        return true;
      } on _NotBonded {
        return false;
      } on Object catch (e) {
        _log.warning('pairing failed: $e');
        await _closeSession(reconnect: false);
        final bonded = await _secure.bond != null;
        _emit(
          state.copyWith(
            status: bonded
                ? ConnectionStatus.linked
                : ConnectionStatus.notPaired,
            error: DeviceError(
              DeviceErrorKind.pairFailed,
              'Couldn\'t connect ($e)',
            ),
          ),
        );
        if (bonded) _scheduleReconnect();
        return false;
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _connect({bool initial = false}) async {
    if (_busy || _disposed) return;
    final bond = await _secure.bond;
    if (bond == null) {
      _emit(DeviceState(autoSync: state.autoSync));
      return;
    }
    _busy = true;
    _reconnectTimer?.cancel();
    final wasOutOfRange = state.status == ConnectionStatus.outOfRange;
    if (initial) _emit(state.copyWith(status: ConnectionStatus.connecting));
    try {
      final DeviceLink link;
      try {
        link = await _transportFor(bond.deviceId).connect(bond.deviceId);
      } on TransportException catch (e) {
        // Unreachable. A 4000 close (or still unreachable after being out of
        // range) keeps us in outOfRange so screen 13 doesn't flicker.
        final status = (e.closeCode == closeOutOfRange || wasOutOfRange)
            ? ConnectionStatus.outOfRange
            : ConnectionStatus.reconnecting;
        _emit(state.copyWith(status: status));
        _scheduleReconnect();
        return;
      }
      _emit(
        state.copyWith(
          status: initial
              ? ConnectionStatus.connecting
              : ConnectionStatus.reconnecting,
        ),
      );
      final session = _startSession(link, bond.deviceId);
      try {
        await _handshake(session);
      } on _NotBonded {
        return;
      } on Object catch (e) {
        _log.warning('reconnect failed: $e');
        await _closeSession(reconnect: false);
        _emit(
          state.copyWith(
            status: ConnectionStatus.reconnecting,
            error: DeviceError(DeviceErrorKind.connectFailed, '$e'),
          ),
        );
        _scheduleReconnect();
      }
    } finally {
      _busy = false;
    }
  }

  _LinkSession _startSession(DeviceLink link, String deviceId) {
    final session = _LinkSession(link, deviceId);
    _session = session;
    session.msgSub = link.messages.listen(
      (m) => _onMessage(session, m),
      onError: (Object e) {
        _log.warning('bad frame: $e');
      },
    );
    session.stateSub = link.state.listen((s) {
      if (s.isClosed) _onLinkClosed(session, s);
    });
    return session;
  }

  /// HELLO handshake (and first-time pairing when [pairAs] is set).
  Future<void> _handshake(_LinkSession s, {String? pairAs}) async {
    final t = timings.handshakeTimeout;
    final advert = await s.advert.future.timeout(t);
    final nonce = (await s.challenge.future.timeout(t)).nonce;

    Bond? bond;
    if (pairAs != null) {
      final pairOk = s.waitFor<PairOkMsg>(t);
      await _sendOn(s, PairRequestMsg(participantId: pairAs));
      final ok = await pairOk;
      bond = Bond(
        deviceId: advert.deviceId,
        bondKey: ok.bondKey,
        participantId: pairAs,
      );
      await _secure.saveBond(bond);
      // A fresh pairing starts a fresh cursor for this device.
      await _db.deviceStateDao.ensure(advert.deviceId, epoch: advert.epoch);
      await _db.deviceStateDao.patch(
        advert.deviceId,
        DeviceStatesCompanion(bondParticipant: Value(pairAs)),
      );
      _log.ok('paired with ${advert.deviceId}, bond stored');
      await _loadDevice(advert.deviceId);
      _emit(state.copyWith(status: ConnectionStatus.linked));
      await _registerDevice(advert.deviceId);
      _emit(state.copyWith(status: ConnectionStatus.connecting));
    } else {
      bond = await _secure.bond;
      if (bond == null) throw StateError('No bond');
    }

    // Epoch check before anything is requested (wearable reset → cursor 0).
    await _engine.onAdvert(advert);

    final helloOk = s.waitFor<HelloOkMsg>(t);
    final sentAt = clock.now().millisecondsSinceEpoch;
    await _sendOn(
      s,
      HelloMsg(
        participantId: bond.participantId,
        proof: helloProof(bondKeyB64: bond.bondKey, nonceB64: nonce),
      ),
    );
    final HelloOkMsg ok;
    try {
      ok = await helloOk;
    } on _WearableError catch (e) {
      if (e.code == ProtocolErrorCode.notBonded) {
        await _handleNotBonded();
        throw const _NotBonded();
      }
      rethrow;
    }
    final receivedAt = clock.now().millisecondsSinceEpoch;
    final offset = _time.onHelloOk(
      helloSentAtMs: sentAt,
      helloOkReceivedAtMs: receivedAt,
      deviceNowMs: ok.deviceNowMs,
    );

    // From here on the engine owns EVENT / SYNC_DONE.
    await _engine.attach(s.deviceId, (m) => _sendOn(s, m));
    await _sendOn(
      s,
      TimeSetMsg(phoneNowMs: clock.now().millisecondsSinceEpoch),
    );
    _lostAt = null;
    _attempt = 0;
    _emit(
      state.copyWith(
        status: ConnectionStatus.connected,
        deviceId: advert.deviceId,
        deviceName: advert.name,
        firmware: advert.firmware,
        isDemo: identical(_transportFor(advert.deviceId), _demo),
        epoch: advert.epoch,
        clockOffsetMs: offset,
        reconnectAttempt: 0,
        clearNextRetry: true,
        clearError: true,
      ),
    );
    await _onStatus(ok.status);
    s.ready = true;
    _startHeartbeat(s);
    // Frames that raced the handshake (e.g. a live EVENT) are processed now,
    // after attach, in arrival order.
    for (final m in s.early) {
      await _dispatch(s, m);
    }
    s.early.clear();
    if (state.autoSync) {
      await _engine.requestSince(expected: ok.status.bufferCount);
    }
  }

  Future<void> _registerDevice(String deviceId) async {
    try {
      await _api.registerDevice(deviceId).timeout(timings.registerTimeout);
      await _secure.setDeviceRegistered();
      _log.ok('server: device $deviceId registered');
    } on Object catch (e) {
      // Not fatal: retried on the next successful connect.
      _log.warning('server: device registration failed ($e), will retry');
    }
  }

  Future<void> _handleNotBonded() async {
    _log.warning(
      'wearable does not recognise this phone (was it reset?) — pair again',
    );
    await _secure.clearBond();
    await _closeSession(reconnect: false);
    _emit(
      DeviceState(
        status: ConnectionStatus.notPaired,
        autoSync: state.autoSync,
        error: const DeviceError(
          DeviceErrorKind.notBonded,
          'Your ONDA+ needs to be paired again.',
        ),
      ),
    );
  }

  // ===========================================================================
  // Frames
  // ===========================================================================

  void _onMessage(_LinkSession s, WearableMessage m) {
    if (!identical(s, _session)) return;
    s.heard();
    _logReceived(m);
    // Handshake waiters first.
    switch (m) {
      case AdvertMsg():
        if (!s.advert.isCompleted) s.advert.complete(m);
        return;
      case ChallengeMsg():
        if (!s.challenge.isCompleted) s.challenge.complete(m);
        return;
      case PingMsg():
        unawaited(_sendOn(s, PongMsg()).catchError((Object _) {}));
        return;
      case PongMsg():
        return;
      case ErrorMsg():
        _log.warning('wearable error ${m.code}: ${m.message}');
        // Only a NOT_BONDED that answers our own HELLO means the bond is gone
        // (handled in _handshake). The same code also arrives *before* HELLO
        // when another phone holds the wearable ("one phone at a time", close
        // 1013) — that must not wipe our bond; we just retry later.
        if (s.failWaiters(_WearableError(m.code, m.message))) return;
        _emit(
          state.copyWith(
            error: DeviceError(
              DeviceErrorKind.protocol,
              '${m.code}: ${m.message}',
            ),
          ),
        );
        return;
      default:
        break;
    }
    if (s.complete(m)) return;
    if (!s.ready) {
      s.early.add(m);
      return;
    }
    s.pending = s.pending.then((_) => _dispatch(s, m)).catchError((Object e) {
      _log.warning('frame handling failed: $e');
    });
  }

  Future<void> _dispatch(_LinkSession s, WearableMessage m) async {
    switch (m) {
      case EventMsg():
        await _engine.onEvent(m);
      case SyncDoneMsg():
        await _engine.onSyncDone(m);
      case StatusMsg():
        await _onStatus(m.status);
      case AckOkMsg():
        break;
      default:
        break;
    }
  }

  Future<void> _onStatus(WearableStatus st) async {
    final now = clock.now();
    final prev = state.wearableStatus;
    // The wearable's clock may jump mid-connection; STATUS lets us notice.
    _time.onStatus(
      receivedAtMs: now.millisecondsSinceEpoch,
      deviceNowMs: st.deviceNowMs,
    );
    _emit(
      state.copyWith(
        wearableStatus: st,
        lastStatusAt: now,
        firmware: st.firmware,
        clockOffsetMs: _time.offsetMs,
      ),
    );
    if (prev != null) {
      if (st.bufferFull && !prev.bufferFull) {
        _log.warning('wearable storage full');
      }
      if (st.battery <= DeviceState.batteryLowThreshold &&
          prev.battery > DeviceState.batteryLowThreshold) {
        _log.warning('wearable battery low (${st.battery}%)');
      }
    }
    final id = state.deviceId;
    if (id != null) {
      await _db.deviceStateDao.patch(
        id,
        DeviceStatesCompanion(
          lastStatusJson: Value(jsonEncode(st.toJson())),
          lastSeenMs: Value(now.millisecondsSinceEpoch),
        ),
      );
    }
  }

  void _onProgress(SyncProgress p) {
    var status = state.status;
    if (p.syncing && status == ConnectionStatus.connected) {
      status = ConnectionStatus.syncing;
    }
    if (!p.syncing && status == ConnectionStatus.syncing) {
      status = ConnectionStatus.connected;
    }
    _emit(
      state.copyWith(
        status: status,
        syncProgress: p,
        lastSavedSeq: p.lastSavedSeq ?? state.lastSavedSeq,
      ),
    );
  }

  // ===========================================================================
  // Heartbeat, link loss and reconnect
  // ===========================================================================

  void _startHeartbeat(_LinkSession s) {
    s.pingTimer = Timer.periodic(timings.pingInterval, (_) {
      if (!identical(s, _session)) return;
      unawaited(_sendOn(s, PingMsg(), log: false).catchError((Object _) {}));
    });
    s.linkLostAfter = timings.linkLostAfter;
    s.onSilence = () {
      if (!identical(s, _session)) return;
      _log.warning(
        'no PONG for ${timings.linkLostAfter.inSeconds} s — link lost',
      );
      unawaited(
        _closeSession(reconnect: true, lostStatus: ConnectionStatus.outOfRange),
      );
    };
    s.heard();
  }

  void _onLinkClosed(_LinkSession s, LinkState ls) {
    if (!identical(s, _session)) return;
    final outOfRange = ls.isOutOfRange;
    _log.warning(
      outOfRange
          ? 'link closed: wearable out of range (4000)'
          : 'link closed${ls.closeCode != null ? ' (${ls.closeCode})' : ''}',
    );
    s.failWaiters(TransportException('Link closed', closeCode: ls.closeCode));
    unawaited(
      _closeSession(
        reconnect: true,
        lostStatus: outOfRange
            ? ConnectionStatus.outOfRange
            : ConnectionStatus.reconnecting,
      ),
    );
  }

  /// Tears the current link down. With [reconnect], moves to [lostStatus]
  /// and schedules the next attempt.
  Future<void> _closeSession({
    required bool reconnect,
    ConnectionStatus? lostStatus,
  }) async {
    final s = _session;
    _session = null;
    if (s != null) {
      _engine.detach();
      s.dispose();
      await s.link.close();
    }
    if (!reconnect || _disposed) return;
    final bonded = await _secure.bond != null;
    if (!bonded) return;
    _lostAt ??= clock.now();
    if (!_busy) {
      _emit(
        state.copyWith(
          status: lostStatus ?? ConnectionStatus.reconnecting,
          syncProgress: const SyncProgress(),
        ),
      );
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || !_foreground) return;
    _reconnectTimer?.cancel();
    final delay = reconnectDelay(
      _attempt,
      sinceLost: clock.now().difference(_lostAt ??= clock.now()),
    );
    _attempt++;
    _emit(
      state.copyWith(
        reconnectAttempt: _attempt,
        nextRetryAt: clock.now().add(delay),
      ),
    );
    _reconnectTimer = Timer(delay, () => unawaited(_connect()));
  }

  /// Every [DeviceTimings.reconnectBase] (3 s) during the fast window, then
  /// doubling up to [DeviceTimings.reconnectMax] (15 s).
  Duration reconnectDelay(int attempt, {required Duration sinceLost}) {
    if (sinceLost < timings.fastRetryWindow) return timings.reconnectBase;
    var d = timings.reconnectBase;
    final over = (sinceLost - timings.fastRetryWindow).inMicroseconds;
    final steps =
        over ~/ timings.reconnectBase.inMicroseconds.clamp(1, 1 << 62) + 1;
    for (var i = 0; i < steps && d < timings.reconnectMax; i++) {
      d *= 2;
    }
    return d > timings.reconnectMax ? timings.reconnectMax : d;
  }

  // ===========================================================================
  // Helpers
  // ===========================================================================

  Future<void> _loadDevice(
    String deviceId, {
    bool registerIfNeeded = false,
  }) async {
    final row = await _db.deviceStateDao.get(deviceId);
    WearableStatus? st;
    if (row?.lastStatusJson != null) {
      try {
        st = WearableStatus.fromJson(
          jsonDecode(row!.lastStatusJson!) as Map<String, Object?>,
        );
      } on Object {
        st = null;
      }
    }
    final epoch = row?.epoch ?? 0;
    final maxSeq = await _db.eventsDao.maxSeq(deviceId, epoch);
    _engine.seedLastSavedSeq(maxSeq);
    _emit(
      state.copyWith(
        deviceId: deviceId,
        deviceName: state.deviceName ?? 'ONDA+ wearable (virtual)',
        isDemo: _demo != null && deviceId == _demo.sim.deviceId,
        wearableStatus: st,
        lastStatusAt: row?.lastSeenMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row!.lastSeenMs!),
        epoch: epoch,
        lastAckedSeq: row?.lastAckedSeq ?? 0,
        lastSavedSeq: maxSeq,
        lastSyncedAt: row?.lastSyncedMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row!.lastSyncedMs!),
      ),
    );
    await _rowSub?.cancel();
    _rowSub = _db.deviceStateDao.watch(deviceId).listen((r) {
      if (r == null || _disposed) return;
      _emit(
        state.copyWith(
          epoch: r.epoch,
          lastAckedSeq: r.lastAckedSeq,
          lastSyncedAt: r.lastSyncedMs == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(r.lastSyncedMs!),
        ),
      );
    });
    if (registerIfNeeded &&
        !await _secure.deviceRegistered &&
        await _secure.accessToken != null) {
      unawaited(_registerDevice(deviceId));
    }
  }

  Future<void> _sendOn(
    _LinkSession s,
    PhoneMessage m, {
    bool log = true,
  }) async {
    if (log && m is! PingMsg && m is! PongMsg) _log.sent(_describeSent(m));
    await s.link.send(m);
  }

  String _describeSent(PhoneMessage m) => switch (m) {
    PairRequestMsg() => '→ PAIR_REQUEST ${m.participantId}',
    HelloMsg() => '→ HELLO',
    TimeSetMsg() =>
      '→ TIME_SET ${_hms.format(DateTime.fromMillisecondsSinceEpoch(m.phoneNowMs))}',
    ReqSinceMsg() => '→ REQ_SINCE afterSeq=${m.afterSeq} epoch=${m.epoch}',
    AckMsg() => '→ ACK upToSeq=${m.upToSeq} epoch=${m.epoch}',
    StatusReqMsg() => '→ STATUS_REQ',
    PingMsg() => '→ PING',
    PongMsg() => '→ PONG',
  };

  void _logReceived(WearableMessage m) {
    final text = switch (m) {
      AdvertMsg() =>
        '← ADVERT ${m.deviceId} · epoch ${m.epoch} · battery ${m.battery}%',
      ChallengeMsg() => '← CHALLENGE',
      PairOkMsg() => '← PAIR_OK',
      HelloOkMsg() =>
        '← HELLO_OK device clock ${_hms.format(DateTime.fromMillisecondsSinceEpoch(m.deviceNowMs))}',
      EventMsg() =>
        '← EVENT seq=${m.seq} · ${_hms.format(DateTime.fromMillisecondsSinceEpoch(_time.correct(m.deviceTimeMs)))}',
      SyncDoneMsg() => '← SYNC_DONE lastSeq=${m.lastSeq}',
      AckOkMsg() => '← ACK_OK freed=${m.freed}',
      StatusMsg() =>
        '← STATUS battery ${m.status.battery}% · buffer ${m.status.bufferCount}/${m.status.bufferCapacity}'
            '${m.status.bufferFull ? ' · full' : ''}',
      ErrorMsg() => '← ERROR ${m.code}',
      PingMsg() || PongMsg() => null,
    };
    if (text != null) _log.received(text);
  }

  void _emit(DeviceState s) {
    if (!_disposed && !isClosed) emit(s);
  }

  @override
  Future<void> close() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    final s = _session;
    _session = null;
    if (s != null) {
      _engine.detach();
      s.dispose();
      await s.link.close();
    }
    await _progressSub?.cancel();
    await _rowSub?.cancel();
    return super.close();
  }
}

class _WearableError implements Exception {
  const _WearableError(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => 'wearable error $code: $message';
}

class _NotBonded implements Exception {
  const _NotBonded();
}

class _Waiter {
  _Waiter(this.test, this.completer);
  final bool Function(WearableMessage) test;
  final Completer<WearableMessage> completer;
}

/// Per-link bookkeeping: handshake waiters, early frames, heartbeat timers.
class _LinkSession {
  _LinkSession(this.link, this.deviceId);
  final DeviceLink link;
  final String deviceId;
  final advert = Completer<AdvertMsg>();
  final challenge = Completer<ChallengeMsg>();
  final List<_Waiter> _waiters = [];
  final List<WearableMessage> early = [];
  StreamSubscription<WearableMessage>? msgSub;
  StreamSubscription<LinkState>? stateSub;
  Future<void> pending = Future.value();
  bool ready = false;
  Timer? pingTimer;
  Timer? _silenceTimer;
  Duration? linkLostAfter;
  void Function()? onSilence;

  Future<T> waitFor<T extends WearableMessage>(Duration timeout) {
    final c = Completer<WearableMessage>();
    _waiters.add(_Waiter((m) => m is T, c));
    return c.future.timeout(timeout).then((m) => m as T);
  }

  bool complete(WearableMessage m) {
    for (final w in List.of(_waiters)) {
      if (w.test(m)) {
        _waiters.remove(w);
        if (!w.completer.isCompleted) w.completer.complete(m);
        return true;
      }
    }
    return false;
  }

  /// Fails every pending waiter; returns true if there was one.
  bool failWaiters(Object error) {
    var any = false;
    for (final c in [advert, challenge]) {
      if (!c.isCompleted) {
        c.completeError(error);
        c.future.ignore();
      }
    }
    for (final w in _waiters) {
      if (!w.completer.isCompleted) {
        w.completer.completeError(error);
        any = true;
      }
    }
    _waiters.clear();
    return any;
  }

  /// Any frame proves the link is alive; PONG is the one guaranteed every
  /// 10 s. 30 s of silence = link lost.
  void heard() {
    final after = linkLostAfter;
    final cb = onSilence;
    if (after == null || cb == null) return;
    _silenceTimer?.cancel();
    _silenceTimer = Timer(after, cb);
  }

  void dispose() {
    pingTimer?.cancel();
    _silenceTimer?.cancel();
    onSilence = null;
    failWaiters(const TransportException('Link closed'));
    unawaited(msgSub?.cancel());
    unawaited(stateSub?.cancel());
  }
}
