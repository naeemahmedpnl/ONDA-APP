import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:uuid/uuid.dart';

import '../domain/messages.dart';
import '../domain/proof.dart';
import '../domain/transport.dart';

/// The phone side of a connection as the simulated wearable sees it.
/// Implemented by [SimLink] (in-process) and by test WebSocket servers.
abstract class SimPhoneConnection {
  /// Deliver one encoded frame to the phone.
  void deliver(String frame);

  /// Close from the wearable side with a WebSocket-style [code].
  void closeFromWearable(int code, String reason);
}

/// One buffered event on the simulated wearable (§5.1).
class SimBufferedEvent {
  SimBufferedEvent({
    required this.eventId,
    required this.seq,
    required this.deviceTimeMs,
  });
  final String eventId;
  final int seq;
  final int deviceTimeMs;

  /// waiting | sent
  String status = 'waiting';

  EventMsg toMessage(int epoch) => EventMsg(
    eventId: eventId,
    epoch: epoch,
    seq: seq,
    deviceTimeMs: deviceTimeMs,
  );
}

/// In-process Dart port of the virtual wearable logic (CLAUDE.md §5.2).
///
/// Used for "Try a demo moment" / "Skip to demo" (no Node wearable needed) and
/// as the wearable in every sync test. All frames go through the real JSON
/// codec, so the phone code under test is exactly what talks to the Node
/// wearable. Extra *test hooks* (below the scenario controls) make the nasty
/// cases deterministic: muted PONGs, missing SYNC_DONE, a dropped live send.
class VirtualWearableSim {
  VirtualWearableSim({
    this.deviceId = 'VW-01',
    this.name = 'ONDA+ wearable (virtual)',
    this.firmware = '0.4.1',
    this.epoch = 1,
    this.battery = 82,
    this.bufferCapacity = 20,
    this.statusInterval = const Duration(seconds: 30),
    Random? random,
  }) : _random = random ?? Random.secure();

  final String deviceId;
  final String name;
  final String firmware;
  final Duration statusInterval;
  final Random _random;
  static const _uuid = Uuid();

  // ---- §5.1 state ------------------------------------------------------------
  int epoch;
  int nextSeq = 1;
  int battery;
  int bufferCapacity;
  final List<SimBufferedEvent> buffer = [];
  bool inRange = true;
  int clockOffsetMs = 0;
  bool hapticsOn = true;
  bool bufferFull = false;
  ({String participantId, String bondKey})? bond;
  final List<String> log = [];

  // ---- test hooks ------------------------------------------------------------
  /// Reply to PING with PONG (turn off to test the 30 s link-lost rule).
  bool respondToPing = true;

  /// Send SYNC_DONE after a REQ_SINCE batch.
  bool sendSyncDone = true;

  /// On the next REQ_SINCE send half the batch, then close the socket (§5.3).
  bool dropLinkMidSync = false;

  /// The next live EVENT is buffered but not sent (creates a gap on the phone).
  bool dropNextLiveSend = false;

  /// Every phone frame received, decoded (assertions in tests).
  final List<PhoneMessage> received = [];
  final _receivedCtrl = StreamController<PhoneMessage>.broadcast(sync: true);
  Stream<PhoneMessage> get onReceived => _receivedCtrl.stream;

  /// Fires after each simulated change ("cue").
  final _cueCtrl = StreamController<SimBufferedEvent>.broadcast(sync: true);
  Stream<SimBufferedEvent> get onCue => _cueCtrl.stream;

  SimPhoneConnection? _phone;
  bool _authed = false;
  String? _nonce;
  Timer? _statusTimer;

  int get deviceNowMs => clock.now().millisecondsSinceEpoch + clockOffsetMs;
  bool get phoneConnected => _phone != null;
  bool get phoneLinked => _phone != null && _authed;
  int get bufferCount => buffer.length;

  WearableStatus get status => WearableStatus(
    battery: battery,
    bufferCount: buffer.length,
    bufferCapacity: bufferCapacity,
    bufferFull: bufferFull,
    firmware: firmware,
    deviceNowMs: deviceNowMs,
    hapticsOn: hapticsOn,
  );

  DeviceAdvert get advert => DeviceAdvert(
    deviceId: deviceId,
    name: name,
    firmware: firmware,
    battery: battery,
    bonded: bond != null,
    epoch: epoch,
  );

  // ---- connection lifecycle -------------------------------------------------

  /// A phone opened a link. Returns false (and closes it) when refused.
  bool acceptPhone(SimPhoneConnection phone) {
    if (!inRange) {
      phone.closeFromWearable(closeOutOfRange, 'out of range');
      return false;
    }
    if (_phone != null) {
      // One phone at a time (§5.2).
      // Same as the Node wearable: NOT_BONDED before any HELLO, close 1013.
      phone.deliver(
        ErrorMsg(
          code: ProtocolErrorCode.notBonded,
          message: 'Another phone is already connected.',
        ).encode(),
      );
      phone.closeFromWearable(1013, 'busy');
      return false;
    }
    _phone = phone;
    _authed = false;
    _nonce = base64Encode(List<int>.generate(16, (_) => _random.nextInt(256)));
    _send(
      AdvertMsg(
        deviceId: deviceId,
        name: name,
        firmware: firmware,
        battery: battery,
        bonded: bond != null,
        epoch: epoch,
        sentAt: deviceNowMs,
      ),
    );
    _send(ChallengeMsg(nonce: _nonce!, sentAt: deviceNowMs));
    _statusTimer = Timer.periodic(statusInterval, (_) {
      if (phoneLinked) _sendStatus();
    });
    return true;
  }

  /// The phone closed its side.
  void phoneDisconnected(SimPhoneConnection phone) {
    if (!identical(phone, _phone)) return;
    _detach();
    _log('info', 'phone disconnected');
  }

  void _detach() {
    _statusTimer?.cancel();
    _statusTimer = null;
    _phone = null;
    _authed = false;
    // Events that were sent but never acknowledged go back to "waiting".
    for (final e in buffer) {
      if (e.status == 'sent') e.status = 'waiting';
    }
  }

  void _closePhone(int code, String reason) {
    final p = _phone;
    if (p == null) return;
    _detach();
    p.closeFromWearable(code, reason);
  }

  // ---- frames from the phone ------------------------------------------------

  void receiveFrame(SimPhoneConnection from, String frame) {
    if (!identical(from, _phone)) return;
    final PhoneMessage m;
    try {
      m = decodePhoneMessage(frame);
    } on ProtocolException catch (e) {
      _send(ErrorMsg(code: e.code, message: e.message));
      return;
    }
    received.add(m);
    _receivedCtrl.add(m);
    _log('in', m.toString());
    switch (m) {
      case PairRequestMsg():
        final key = base64Encode(
          List<int>.generate(32, (_) => _random.nextInt(256)),
        );
        bond = (participantId: m.participantId, bondKey: key);
        _authed = true;
        _send(PairOkMsg(bondKey: key, sentAt: deviceNowMs));
      case HelloMsg():
        final b = bond;
        final nonce = _nonce;
        final ok =
            b != null &&
            nonce != null &&
            b.participantId == m.participantId &&
            helloProof(bondKeyB64: b.bondKey, nonceB64: nonce) == m.proof;
        if (!ok) {
          _send(
            ErrorMsg(
              code: ProtocolErrorCode.notBonded,
              message: 'Proof did not match the stored bond.',
            ),
          );
          _closePhone(1008, 'not bonded');
          return;
        }
        _authed = true;
        _send(
          HelloOkMsg(
            deviceNowMs: deviceNowMs,
            status: status,
            sentAt: deviceNowMs,
          ),
        );
      case TimeSetMsg():
        // Informational only: the wearable does NOT change its clock (§4.2),
        // so the phone's correction can be demonstrated.
        _log('info', 'phone time ${m.phoneNowMs}');
      case ReqSinceMsg():
        if (!_authed) return _notBonded();
        _handleReqSince(m);
      case AckMsg():
        if (!_authed) return _notBonded();
        _handleAck(m);
      case StatusReqMsg():
        _sendStatus();
      case PingMsg():
        if (respondToPing) _send(PongMsg(sentAt: deviceNowMs));
      case PongMsg():
        break;
    }
  }

  void _notBonded() => _send(
    ErrorMsg(code: ProtocolErrorCode.notBonded, message: 'Say HELLO first.'),
  );

  void _handleReqSince(ReqSinceMsg m) {
    // A phone asking about an old epoch gets everything we hold (all of it
    // belongs to the current epoch).
    final batch =
        buffer.where((e) => m.epoch != epoch || e.seq > m.afterSeq).toList()
          ..sort((a, b) => a.seq.compareTo(b.seq));
    if (dropLinkMidSync) {
      dropLinkMidSync = false;
      final half = batch.length ~/ 2;
      for (final e in batch.take(half)) {
        e.status = 'sent';
        _send(e.toMessage(epoch));
      }
      _log('warning', 'drop link mid-sync after $half of ${batch.length}');
      _closePhone(1006, 'dropped mid-sync');
      return;
    }
    for (final e in batch) {
      e.status = 'sent';
      _send(e.toMessage(epoch));
    }
    if (sendSyncDone) {
      // lastSeq = newest seq assigned in this epoch (matches the Node wearable).
      _send(SyncDoneMsg(lastSeq: nextSeq - 1, sentAt: deviceNowMs));
    }
  }

  int? lastAckUpTo;

  void _handleAck(AckMsg m) {
    if (m.epoch != epoch) return;
    lastAckUpTo = m.upToSeq;
    final before = buffer.length;
    buffer.removeWhere((e) => e.seq <= m.upToSeq);
    final freed = before - buffer.length;
    if (buffer.length < bufferCapacity) bufferFull = false;
    _send(AckOkMsg(freed: freed, sentAt: deviceNowMs));
    _sendStatus();
  }

  // ---- scenario controls (§5.3) --------------------------------------------

  /// "Simulate a detected change". Returns the new event, or null when the
  /// buffer was full and the event was dropped (demo policy).
  SimBufferedEvent? simulateChange() {
    if (buffer.length >= bufferCapacity) {
      bufferFull = true;
      _log('warning', 'buffer full: event dropped');
      if (phoneLinked) _sendStatus();
      return null;
    }
    final e = _create();
    _cueCtrl.add(e);
    if (phoneLinked) {
      if (dropNextLiveSend) {
        dropNextLiveSend = false;
      } else {
        e.status = 'sent';
        _send(e.toMessage(epoch));
      }
    }
    return e;
  }

  SimBufferedEvent _create() {
    final e = SimBufferedEvent(
      eventId: _uuid.v4(),
      seq: nextSeq++,
      deviceTimeMs: deviceNowMs,
    );
    buffer.add(e);
    if (buffer.length >= bufferCapacity) bufferFull = true;
    return e;
  }

  void setInRange(bool value) {
    inRange = value;
    if (!value) _closePhone(closeOutOfRange, 'out of range');
  }

  void setBattery(int value) {
    battery = value.clamp(0, 100);
    if (phoneLinked) _sendStatus();
  }

  void setClockOffset(int ms) => clockOffsetMs = ms;

  /// Creates events until the buffer is full (no live send).
  void fillBuffer() {
    while (buffer.length < bufferCapacity) {
      _create();
    }
    bufferFull = true;
    if (phoneLinked) _sendStatus();
  }

  /// Re-sends the last sent EVENT with the same eventId.
  void sendDuplicate() {
    final sent = buffer.where((e) => e.status == 'sent').toList();
    if (sent.isEmpty || !phoneLinked) return;
    _send(sent.last.toMessage(epoch));
  }

  /// Creates 2 events and sends seq n+1 before n.
  void sendOutOfOrder() {
    final a = _create();
    final b = _create();
    if (!phoneLinked) return;
    a.status = 'sent';
    b.status = 'sent';
    _send(b.toMessage(epoch));
    _send(a.toMessage(epoch));
  }

  /// Clears buffer and bond, epoch+1, nextSeq=1.
  void reset() {
    buffer.clear();
    bond = null;
    bufferFull = false;
    epoch += 1;
    nextSeq = 1;
    _closePhone(1012, 'reset');
  }

  /// A standalone event for "Try a demo moment" when the phone is linked to
  /// another wearable: same shape as a live EVENT, never buffered here.
  EventMsg mintDemoEvent() => EventMsg(
    eventId: _uuid.v4(),
    epoch: epoch,
    seq: nextSeq++,
    deviceTimeMs: deviceNowMs,
  );

  // ---- outgoing ------------------------------------------------------------

  void _sendStatus() => _send(StatusMsg(status: status, sentAt: deviceNowMs));

  void _send(WearableMessage m) {
    final p = _phone;
    if (p == null) return;
    _log('out', m.toString());
    p.deliver(m.encode());
  }

  void _log(String dir, String text) {
    log.add('$dir $text');
    if (log.length > 200) log.removeAt(0);
  }

  void dispose() {
    _closePhone(1001, 'shutdown');
    unawaited(_receivedCtrl.close());
    unawaited(_cueCtrl.close());
  }
}

/// [DeviceTransport] backed by an in-process [VirtualWearableSim].
class SimTransport implements DeviceTransport {
  SimTransport(this.sim);
  final VirtualWearableSim sim;

  @override
  Stream<DeviceAdvert> scan({
    Duration timeout = const Duration(seconds: 10),
  }) async* {
    if (!sim.inRange) throw const TransportException('No wearable found');
    yield sim.advert;
  }

  @override
  Future<DeviceLink> connect(String deviceId) async {
    if (deviceId != sim.deviceId) {
      throw TransportException('No wearable $deviceId');
    }
    if (!sim.inRange) {
      throw const TransportException(
        'Wearable out of range',
        closeCode: closeOutOfRange,
      );
    }
    final link = SimLink._(sim);
    if (!sim.acceptPhone(link)) {
      throw TransportException(
        'Wearable refused the connection',
        closeCode: link._closeCode,
      );
    }
    return link;
  }
}

/// Phone end of an in-process link. Frames are delivered asynchronously (as a
/// socket would) but in order.
class SimLink implements DeviceLink, SimPhoneConnection {
  SimLink._(this._sim) {
    _stateCtrl.add(const LinkState.open());
  }

  final VirtualWearableSim _sim;
  final _msgCtrl = StreamController<WearableMessage>();
  final _stateCtrl = StreamController<LinkState>();
  bool _closed = false;
  int? _closeCode;

  @override
  Stream<WearableMessage> get messages => _msgCtrl.stream;
  @override
  Stream<LinkState> get state => _stateCtrl.stream;

  @override
  Future<void> send(PhoneMessage m) async {
    if (_closed) throw const TransportException('Link is closed');
    final frame = m.encode();
    scheduleMicrotask(() {
      if (!_closed) _sim.receiveFrame(this, frame);
    });
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _finish(1000, 'phone closed');
    _sim.phoneDisconnected(this);
  }

  @override
  void deliver(String frame) {
    scheduleMicrotask(() {
      if (_closed) return;
      try {
        _msgCtrl.add(decodeWearableMessage(frame));
      } on ProtocolException catch (e) {
        _msgCtrl.addError(e);
      }
    });
  }

  @override
  void closeFromWearable(int code, String reason) {
    _closeCode = code;
    // After frames already in flight, like a real socket.
    scheduleMicrotask(() => _finish(code, reason));
  }

  void _finish(int code, String reason) {
    if (_closed) return;
    _closed = true;
    _closeCode = code;
    // Report "closed" only after every frame received before the close has
    // been delivered, so the listener never drops a frame that arrived first.
    unawaited(
      _msgCtrl.close().whenComplete(() {
        _stateCtrl.add(LinkState.closed(code: code, reason: reason));
        unawaited(_stateCtrl.close());
      }),
    );
  }
}
