import 'dart:async';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;

import '../../core/logging/sync_logger.dart';
import '../../data/db/app_database.dart';
import '../device/domain/messages.dart';
import '../moments/domain/moment.dart';
import 'time_correction.dart';

/// Sends one frame on the current link (throws if the link is gone).
typedef LinkSender = Future<void> Function(PhoneMessage message);

/// Catch-up progress for the UI ("{a} of {b} moments synced").
class SyncProgress {
  const SyncProgress({
    this.syncing = false,
    this.received = 0,
    this.expected = 0,
    this.lastSavedSeq,
    this.lastBatchNew,
  });

  final bool syncing;

  /// Events received in the current catch-up batch (new or duplicate).
  final int received;

  /// What the wearable said it holds when we asked (0 = unknown).
  final int expected;
  final int? lastSavedSeq;

  /// New events stored by the last finished batch.
  final int? lastBatchNew;

  double get fraction => expected <= 0
      ? (syncing ? 0 : 1)
      : (received / expected).clamp(0, 1).toDouble();

  @override
  bool operator ==(Object other) =>
      other is SyncProgress &&
      other.syncing == syncing &&
      other.received == received &&
      other.expected == expected &&
      other.lastSavedSeq == lastSavedSeq &&
      other.lastBatchNew == lastBatchNew;

  @override
  int get hashCode =>
      Object.hash(syncing, received, expected, lastSavedSeq, lastBatchNew);
}

/// The heart of the demo (CLAUDE.md §6.6): turns wearable EVENT frames into
/// committed rows and acknowledges them safely.
///
/// Guarantees, and why:
/// * **Commit before ACK.** The wearable frees an event as soon as it sees an
///   ACK covering it. If we acknowledged before the row was durable, a crash
///   in between would lose the event forever. So ACKs are only computed from
///   what is already in the database.
/// * **ACK only a contiguous prefix.** `upTo` is the highest seq such that every
///   seq in (lastAckedSeq, upTo] is stored. Events can arrive out of order or
///   with holes (dropped frame); acknowledging past a hole would free the
///   missing event on the wearable before we ever got it.
/// * **Dedupe by event id.** Live sends, catch-up resends and resends after a
///   crash all carry the same eventId; `ON CONFLICT DO NOTHING` makes repeats
///   harmless, and the outbox row is only written when the insert happened.
/// * **Never delete because of an ACK.** The ACK frees wearable storage only;
///   the phone keeps its copy for the participant and the outbox.
/// * **Serial processing.** Every input is handled on one queue so commits and
///   ACK calculations happen in arrival order without interleaving.
class SyncEngine {
  SyncEngine({
    required this._db,
    required this._log,
    required this._time,
    this.ackDebounce = const Duration(milliseconds: 300),
    this.gapRetryDelay = const Duration(seconds: 2),
    this.momentWindow = const Duration(minutes: 5),
  });

  final AppDatabase _db;
  final SyncLogger _log;
  final TimeCorrection _time;
  final Duration ackDebounce;
  final Duration gapRetryDelay;
  final Duration momentWindow;

  final _momentsCtrl = StreamController<MomentNoticed>.broadcast();
  final _progressCtrl = StreamController<SyncProgress>.broadcast();

  Future<void> _queue = Future.value();

  String? _deviceId;
  int _epoch = 0;
  int _lastAcked = 0;
  LinkSender? _send;

  bool _catchUp = false;
  int _catchUpAfterSeq = 0;
  final List<int> _batchSeqs = [];
  int _batchNew = 0;
  int _expected = 0;
  int? _lastSavedSeq;
  SyncProgress _progress = const SyncProgress();

  Timer? _ackTimer;
  Timer? _gapTimer;
  bool _disposed = false;

  /// Live moments (§6.8) — consumed by the moment alerts / Home banner.
  Stream<MomentNoticed> get moments => _momentsCtrl.stream;

  /// Catch-up progress.
  Stream<SyncProgress> get progress => _progressCtrl.stream;
  SyncProgress get currentProgress => _progress;

  int get lastAckedSeq => _lastAcked;
  int get epoch => _epoch;
  String? get deviceId => _deviceId;
  bool get isCatchingUp => _catchUp;

  /// Waits until everything queued so far has been processed (tests).
  Future<void> get idle => _queue;

  // ---------------------------------------------------------------------------
  // Link lifecycle (called by DeviceCubit)
  // ---------------------------------------------------------------------------

  /// A link to [deviceId] is open; [send] writes to it.
  Future<void> attach(String deviceId, LinkSender send) => _enqueue(() async {
    _cancelTimers();
    _deviceId = deviceId;
    _send = send;
    _catchUp = false;
    final row = await _db.deviceStateDao.ensure(deviceId);
    _epoch = row.epoch;
    _lastAcked = row.lastAckedSeq;
  });

  /// The link is gone. Pending ACKs are dropped on purpose: whatever was
  /// committed but not acknowledged is simply re-sent by the wearable on the
  /// next REQ_SINCE and deduplicated here.
  void detach() {
    _cancelTimers();
    _send = null;
    if (_catchUp) {
      _catchUp = false;
      _emitProgress(syncing: false);
    }
  }

  /// ADVERT carries the wearable's epoch. A higher epoch means the wearable
  /// was reset and its seq numbers restarted at 1, so our cursor must too.
  Future<void> onAdvert(AdvertMsg advert) => _enqueue(() async {
    final id = advert.deviceId;
    final row = await _db.deviceStateDao.ensure(id);
    if (advert.epoch != row.epoch) {
      if (row.epoch != 0) {
        _log.warning(
          'wearable reset (epoch ${row.epoch} → ${advert.epoch}), cursor back to 0',
        );
      }
      await _db.deviceStateDao.setCursor(
        id,
        epoch: advert.epoch,
        lastAckedSeq: 0,
      );
      if (id == _deviceId) {
        _epoch = advert.epoch;
        _lastAcked = 0;
      }
    } else if (id == _deviceId) {
      _epoch = row.epoch;
      _lastAcked = row.lastAckedSeq;
    }
  });

  /// Sends `REQ_SINCE(lastAckedSeq, epoch)` and treats the following EVENTs as
  /// a catch-up batch until SYNC_DONE. [expected] is the wearable's last
  /// reported buffer count, used only for the progress bar.
  Future<void> requestSince({int expected = 0}) =>
      _enqueue(() => _requestSince(expected));

  Future<void> _requestSince(int expected) async {
    final send = _send;
    if (send == null) return;
    _catchUp = true;
    _catchUpAfterSeq = _lastAcked;
    _batchSeqs.clear();
    _batchNew = 0;
    _expected = expected;
    _emitProgress(syncing: true);
    try {
      await send(ReqSinceMsg(afterSeq: _lastAcked, epoch: _epoch));
    } on Object {
      _catchUp = false;
      _emitProgress(syncing: false);
    }
  }

  // ---------------------------------------------------------------------------
  // Frames
  // ---------------------------------------------------------------------------

  Future<void> onEvent(EventMsg e) => _enqueue(() async {
    final deviceId = _deviceId;
    if (deviceId == null) return;
    await _store(e, deviceId: deviceId, live: !_catchUp);
    if (e.epoch != _epoch) {
      _log.warning(
        'event seq=${e.seq} from epoch ${e.epoch} (current $_epoch) saved, not acknowledged',
      );
      return;
    }
    if (_catchUp) {
      _batchSeqs.add(e.seq);
      _emitProgress(syncing: true);
    }
    _scheduleAck();
  });

  /// End of a catch-up batch: acknowledge immediately (no debounce).
  Future<void> onSyncDone(SyncDoneMsg m) => _enqueue(() async {
    final deviceId = _deviceId;
    if (deviceId == null) return;
    _ackTimer?.cancel();
    if (_catchUp) {
      _applyMissingFloor();
    }
    await _ack();
    if (_catchUp) {
      final now = clock.now().millisecondsSinceEpoch;
      final duplicates = _batchSeqs.length - _batchNew;
      _log.ok('caught up: $_batchNew new · $duplicates duplicates ignored');
      if (_batchNew > 0) await _db.syncHistoryDao.add(now, _batchNew);
      await _db.deviceStateDao.patch(
        deviceId,
        DeviceStatesCompanion(lastSyncedMs: Value(now)),
      );
      _catchUp = false;
      _emitProgress(syncing: false, lastBatchNew: _batchNew);
    }
  });

  /// "Try a demo moment" while linked to another wearable: store a simulated
  /// live event exactly like a real one (dedupe, outbox, moment) without any
  /// link or ACK.
  Future<void> ingestDemoEvent(EventMsg e, {required String deviceId}) =>
      _enqueue(() async {
        await _db.deviceStateDao.ensure(deviceId, epoch: e.epoch);
        // The simulated wearable runs on the phone's clock: no correction.
        await _store(
          e,
          deviceId: deviceId,
          live: true,
          source: EventSource.demo,
          correctedOverride: e.deviceTimeMs,
        );
      });

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<void> _store(
    EventMsg e, {
    required String deviceId,
    required bool live,
    String? source,
    int? correctedOverride,
  }) async {
    final now = clock.now().millisecondsSinceEpoch;
    final corrected = correctedOverride ?? _time.correct(e.deviceTimeMs);
    // ONE transaction: event row + outbox row (only when inserted).
    final inserted = await _db.eventsDao.insertWithOutbox(
      EventsCompanion.insert(
        eventId: e.eventId,
        deviceId: deviceId,
        epoch: e.epoch,
        seq: e.seq,
        kind: Value(e.kind),
        deviceTimeMs: e.deviceTimeMs,
        correctedTimeMs: corrected,
        receivedAtMs: now,
        source: Value(
          source ?? (live ? EventSource.live : EventSource.catchup),
        ),
      ),
      now,
    );
    if (!inserted) {
      _log.warning('duplicate ignored seq=${e.seq}');
      return;
    }
    if (_catchUp && source == null) _batchNew++;
    _lastSavedSeq = e.seq;
    _log.ok('saved event #${e.seq}');
    // A moment is a *live* event that is still recent when it reaches us;
    // catch-up events are "noticed while away" (§6.8).
    if (live && corrected >= now - momentWindow.inMilliseconds) {
      _momentsCtrl.add(
        MomentNoticed(
          eventId: e.eventId,
          deviceId: deviceId,
          seq: e.seq,
          correctedTimeMs: corrected,
        ),
      );
    }
    if (!_catchUp) _emitProgress(syncing: false);
  }

  void _scheduleAck() {
    // Debounce: a burst of live events gets one ACK, 300 ms after the last.
    _ackTimer?.cancel();
    _ackTimer = Timer(ackDebounce, () => _enqueue(_ack));
  }

  /// A finished catch-up batch that starts above lastAcked+1 means the
  /// wearable no longer holds the seqs in between (it sends *every* buffered
  /// event after `afterSeq`). They were acknowledged in an earlier life of this
  /// phone (e.g. data wiped) and can never arrive; without moving the cursor
  /// past them the contiguous-prefix rule would never ACK again and the
  /// wearable would fill up.
  void _applyMissingFloor() {
    if (_catchUpAfterSeq != _lastAcked) return;
    final inBatch = _batchSeqs.where((s) => s > _lastAcked).toList();
    if (inBatch.isEmpty) return;
    final minSeq = inBatch.reduce((a, b) => a < b ? a : b);
    if (minSeq > _lastAcked + 1) {
      _log.warning(
        'seq ${_lastAcked + 1}–${minSeq - 1} no longer on the wearable, skipping',
      );
      _lastAcked = minSeq - 1;
    }
  }

  Future<void> _ack() async {
    final deviceId = _deviceId;
    final send = _send;
    if (deviceId == null || send == null) return;
    final seqs = await _db.eventsDao.seqsAfter(deviceId, _epoch, _lastAcked);
    final upTo = _contiguousUpTo(seqs, _lastAcked);
    if (upTo > _lastAcked) {
      try {
        await send(AckMsg(upToSeq: upTo, epoch: _epoch));
      } on Object {
        // Link died: nothing acknowledged, the wearable will resend.
        return;
      }
      // Persist the cursor only after the ACK went out (and long after commit).
      _lastAcked = upTo;
      await _db.deviceStateDao.setCursor(
        deviceId,
        epoch: _epoch,
        lastAckedSeq: upTo,
      );
    }
    final gap = seqs.any((s) => s > upTo);
    if (gap) {
      _scheduleGapRetry(upTo);
    } else {
      _gapTimer?.cancel();
      _gapTimer = null;
    }
  }

  /// Highest seq s such that every seq in (from, s] is in [sortedSeqs].
  static int _contiguousUpTo(List<int> sortedSeqs, int from) {
    var upTo = from;
    for (final s in sortedSeqs) {
      if (s <= upTo) continue;
      if (s != upTo + 1) break;
      upTo = s;
    }
    return upTo;
  }

  void _scheduleGapRetry(int upTo) {
    if (_gapTimer?.isActive ?? false) return;
    // Give out-of-order frames a moment to arrive, then ask again from the
    // cursor; whatever we already have comes back as harmless duplicates.
    _gapTimer = Timer(
      gapRetryDelay,
      () => _enqueue(() async {
        _gapTimer = null;
        final deviceId = _deviceId;
        if (deviceId == null || _send == null) return;
        final seqs = await _db.eventsDao.seqsAfter(
          deviceId,
          _epoch,
          _lastAcked,
        );
        final upTo = _contiguousUpTo(seqs, _lastAcked);
        if (!seqs.any((s) => s > upTo)) {
          await _ack(); // the late frame arrived meanwhile
          return;
        }
        if (_catchUp) return; // a batch is already on its way
        _log.warning('gap after seq=$_lastAcked, asking again');
        await _requestSince(0);
      }),
    );
  }

  void _emitProgress({required bool syncing, int? lastBatchNew}) {
    _progress = SyncProgress(
      syncing: syncing,
      received: syncing ? _batchSeqs.length : 0,
      expected: syncing ? _expected : 0,
      lastSavedSeq: _lastSavedSeq,
      lastBatchNew: lastBatchNew ?? _progress.lastBatchNew,
    );
    if (!_progressCtrl.isClosed) _progressCtrl.add(_progress);
  }

  void _cancelTimers() {
    _ackTimer?.cancel();
    _ackTimer = null;
    _gapTimer?.cancel();
    _gapTimer = null;
  }

  Future<void> _enqueue(Future<void> Function() job) {
    if (_disposed) return Future.value();
    final next = _queue.then((_) => job()).catchError((
      Object e,
      StackTrace st,
    ) {
      _log.warning('sync error: $e');
    });
    _queue = next;
    return next;
  }

  /// Seeds the last saved seq shown in the sync log grid.
  void seedLastSavedSeq(int? seq) => _lastSavedSeq ??= seq;

  Future<void> dispose() async {
    detach();
    await _queue;
    _disposed = true;
    await _momentsCtrl.close();
    await _progressCtrl.close();
  }
}
