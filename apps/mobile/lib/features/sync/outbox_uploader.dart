import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';

import '../../core/logging/sync_logger.dart';
import '../../data/api/api_client.dart';
import '../../data/db/app_database.dart';

/// What the sync-log grid and the Home/Device screens show about uploads.
class OutboxStatus {
  const OutboxStatus({
    this.waiting = 0,
    this.parked = 0,
    this.serverOnline,
    this.lastUploadAt,
    this.lastError,
  });

  /// Unsent jobs that will be retried ("2 waiting").
  final int waiting;

  /// Jobs the server rejected with 4xx (kept, not retried).
  final int parked;

  /// Result of the last `/health` check or upload (null = not checked yet).
  final bool? serverOnline;
  final DateTime? lastUploadAt;
  final String? lastError;

  OutboxStatus copyWith({
    int? waiting,
    int? parked,
    bool? serverOnline,
    DateTime? lastUploadAt,
    String? lastError,
    bool clearError = false,
  }) => OutboxStatus(
    waiting: waiting ?? this.waiting,
    parked: parked ?? this.parked,
    serverOnline: serverOnline ?? this.serverOnline,
    lastUploadAt: lastUploadAt ?? this.lastUploadAt,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );

  @override
  bool operator ==(Object other) =>
      other is OutboxStatus &&
      other.waiting == waiting &&
      other.parked == parked &&
      other.serverOnline == serverOnline &&
      other.lastUploadAt == lastUploadAt &&
      other.lastError == lastError;

  @override
  int get hashCode =>
      Object.hash(waiting, parked, serverOnline, lastUploadAt, lastError);
}

/// Outcome of "Replay outbox".
class ReplayResult {
  const ReplayResult({
    required this.sent,
    required this.stored,
    required this.duplicates,
  });
  final int sent;
  final int stored;
  final int duplicates;
}

/// Uploads the outbox to the backend (CLAUDE.md §6.7).
///
/// * Runs on every new outbox row, every [interval], and on connectivity
///   change; one drain at a time (a kick during a drain causes one more pass).
/// * Takes ≤ [batchSize] due rows: events go together to `/events/batch`;
///   sessions, check-ins and consents one POST each (idempotent on the server).
/// * 2xx → `sent_at`. Network error / 5xx → `next_try_at = now + min(60 s, 2^attempts s)`.
///   4xx → parked with `last_error` (retrying can't help) and logged.
/// * The server dedupes by id, so a retry after a lost response is harmless —
///   which is exactly what Replay outbox demonstrates.
class OutboxUploader {
  OutboxUploader({
    required this._db,
    required this._api,
    required this._log,
    Stream<Object?>? connectivityChanges,
    this._canUpload,
    this.interval = const Duration(seconds: 5),
    this.batchSize = 50,
    this.maxBackoff = const Duration(seconds: 60),
  }) : _connectivity = connectivityChanges;

  final AppDatabase _db;
  final ApiClient _api;
  final SyncLogger _log;
  final Stream<Object?>? _connectivity;
  final Future<bool> Function()? _canUpload;
  final Duration interval;
  final int batchSize;
  final Duration maxBackoff;

  final _statusCtrl = StreamController<OutboxStatus>.broadcast();
  OutboxStatus _status = const OutboxStatus();
  Timer? _timer;
  StreamSubscription<Object?>? _connSub;
  StreamSubscription<OutboxCounts>? _countSub;
  int _lastWaiting = 0;

  bool _draining = false;
  bool _again = false;
  Future<void>? _drainFuture;

  /// Current status first (at listen time), then every change.
  Stream<OutboxStatus> get status {
    late final StreamController<OutboxStatus> c;
    StreamSubscription<OutboxStatus>? sub;
    c = StreamController<OutboxStatus>(
      onListen: () {
        c.add(_status);
        sub = _statusCtrl.stream.listen(c.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  OutboxStatus get currentStatus => _status;

  /// Starts the loop (timer + connectivity + new-row trigger).
  void start() {
    _timer ??= Timer.periodic(interval, (_) => unawaited(_tick()));
    _connSub ??= _connectivity?.listen((_) {
      _log.info('connectivity changed, retrying uploads');
      unawaited(kick(force: true));
    });
    _countSub ??= _db.outboxDao.watchCounts().listen((c) {
      final grew = c.waiting > _lastWaiting;
      _lastWaiting = c.waiting;
      _setStatus(_status.copyWith(waiting: c.waiting, parked: c.parked));
      if (grew) unawaited(kick());
    });
    unawaited(_tick());
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _connSub?.cancel();
    _connSub = null;
    await _countSub?.cancel();
    _countSub = null;
  }

  Future<void> _tick() async {
    await checkHealth();
    await kick();
  }

  /// `GET /health` → Server Online/Offline.
  Future<bool> checkHealth() async {
    final ok = await _api.health();
    if (_status.serverOnline != ok) {
      _log.info(ok ? 'server online' : 'server offline');
    }
    _setStatus(_status.copyWith(serverOnline: ok));
    return ok;
  }

  /// Runs a drain now. [force] also makes backed-off rows due immediately
  /// (connectivity came back — no point waiting out the backoff).
  Future<void> kick({bool force = false}) async {
    if (force) {
      await _db.customStatement(
        'UPDATE outbox SET next_try_at_ms = ? WHERE sent_at_ms IS NULL AND next_try_at_ms IS NOT NULL',
        [clock.now().millisecondsSinceEpoch],
      );
    }
    if (_draining) {
      _again = true;
      await _drainFuture;
      return;
    }
    _draining = true;
    final f = _drainLoop();
    _drainFuture = f;
    try {
      await f;
    } finally {
      _draining = false;
    }
  }

  Future<void> _drainLoop() async {
    do {
      _again = false;
      await _drainOnce();
    } while (_again);
  }

  Future<void> _drainOnce() async {
    final can = _canUpload;
    if (can != null && !await can()) return;
    while (true) {
      final now = clock.now().millisecondsSinceEpoch;
      final due = await _db.outboxDao.due(now, limit: batchSize);
      if (due.isEmpty) return;
      final progressed = await _upload(due);
      if (!progressed) return; // server down: wait for the next trigger
    }
  }

  /// Returns false when the batch hit a retryable failure.
  Future<bool> _upload(List<OutboxRow> rows) async {
    var ok = true;
    final events = rows.where((r) => r.kind == OutboxKind.event).toList();
    if (events.isNotEmpty) ok = await _uploadEvents(events) && ok;
    for (final r in rows.where((r) => r.kind != OutboxKind.event)) {
      if (!ok) break; // server is down; leave the rest for later
      ok = await _uploadOne(r) && ok;
    }
    return ok;
  }

  Future<bool> _uploadEvents(List<OutboxRow> rows) async {
    final found = await _db.eventsDao.byIds(rows.map((r) => r.ref));
    final byId = {for (final e in found) e.eventId: e};
    final missing = rows.where((r) => !byId.containsKey(r.ref)).toList();
    if (missing.isNotEmpty) {
      await _db.outboxDao.park(
        missing.map((r) => r.id),
        attempts: 0,
        error: 'local row missing',
      );
    }
    final present = rows.where((r) => byId.containsKey(r.ref)).toList();
    if (present.isEmpty) return true;
    final dtos = present.map((r) => _eventDto(byId[r.ref]!)).toList();
    try {
      final res = await _api.uploadEvents(dtos);
      final now = clock.now();
      await _db.outboxDao.markSent(
        present.map((r) => r.id),
        now.millisecondsSinceEpoch,
      );
      _log.ok(
        'uploaded ${dtos.length} event${dtos.length == 1 ? '' : 's'} → server: '
        '${res.stored} new · ${res.duplicates} duplicates ignored',
      );
      _setStatus(
        _status.copyWith(
          serverOnline: true,
          lastUploadAt: now,
          clearError: true,
        ),
      );
      return true;
    } on ApiException catch (e) {
      return _fail(present, e, 'events');
    }
  }

  Future<bool> _uploadOne(OutboxRow r) async {
    try {
      switch (r.kind) {
        case OutboxKind.session:
          final s = await _db.pauseDao.sessionById(r.ref);
          if (s == null) return await _parkMissing(r);
          final res = await _api.postSession(
            SessionDto(
              sessionId: s.sessionId,
              momentEventId: s.momentEventId,
              startedAtMs: s.startedAtMs,
              endedAtMs: s.endedAtMs,
              plannedBreaths: s.plannedBreaths,
              completedBreaths: s.completedBreaths,
              endedEarly: s.endedEarly,
              patternInSec: s.patternInSec,
              patternOutSec: s.patternOutSec,
            ),
          );
          _log.ok(
            'uploaded session${res.duplicate ? ' (duplicate ignored)' : ''}',
          );
        case OutboxKind.checkin:
          final c = await _db.pauseDao.checkinById(r.ref);
          if (c == null) return await _parkMissing(r);
          final res = await _api.postCheckin(
            CheckinDto(
              checkinId: c.checkinId,
              sessionId: c.sessionId,
              answer: c.answer,
              atMs: c.atMs,
            ),
          );
          _log.ok(
            'uploaded check-in "${c.answer}"${res.duplicate ? ' (duplicate ignored)' : ''}',
          );
        case OutboxKind.consent:
          final id = int.tryParse(r.ref);
          final c = id == null ? null : await _db.consentsDao.byId(id);
          if (c == null) return await _parkMissing(r);
          await _api.postConsent(
            ConsentDto(
              purpose: c.purpose,
              version: c.version,
              granted: c.granted,
            ),
          );
          _log.ok('uploaded consent ${c.purpose}=${c.granted}');
        default:
          await _db.outboxDao.park(
            [r.id],
            attempts: r.attempts,
            error: 'unknown kind ${r.kind}',
          );
          return true;
      }
      final now = clock.now();
      await _db.outboxDao.markSent([r.id], now.millisecondsSinceEpoch);
      _setStatus(
        _status.copyWith(
          serverOnline: true,
          lastUploadAt: now,
          clearError: true,
        ),
      );
      return true;
    } on ApiException catch (e) {
      return _fail([r], e, r.kind);
    }
  }

  Future<bool> _parkMissing(OutboxRow r) async {
    await _db.outboxDao.park(
      [r.id],
      attempts: r.attempts,
      error: 'local row missing',
    );
    return true;
  }

  Future<bool> _fail(List<OutboxRow> rows, ApiException e, String what) async {
    final message = e.statusCode == null
        ? 'network: ${e.message}'
        : '${e.statusCode}: ${e.message}';
    if (e.isClientError) {
      // The server understood and refused; retrying the same body can't help.
      for (final r in rows) {
        await _db.outboxDao.park(
          [r.id],
          attempts: r.attempts + 1,
          error: message,
        );
      }
      _log.warning('upload $what rejected ($message), parked ${rows.length}');
      _setStatus(_status.copyWith(serverOnline: true, lastError: message));
      return true;
    }
    final now = clock.now().millisecondsSinceEpoch;
    for (final r in rows) {
      final attempts = r.attempts + 1;
      await _db.outboxDao.markRetry(
        r.id,
        attempts: attempts,
        nextTryAtMs: now + backoffFor(attempts).inMilliseconds,
        error: message,
      );
    }
    final delay = backoffFor(rows.first.attempts + 1);
    _log.warning(
      'upload $what failed ($message), retry in ${delay.inSeconds} s',
    );
    _setStatus(_status.copyWith(serverOnline: false, lastError: message));
    return false;
  }

  /// min(60 s, 2^attempts s).
  Duration backoffFor(int attempts) {
    final secs = pow(2, attempts.clamp(0, 30)).toInt();
    final d = Duration(seconds: secs);
    return d > maxBackoff ? maxBackoff : d;
  }

  /// Demo only (§6.7): re-POST the last 10 *sent* events. The server must
  /// answer with duplicates; nothing changes locally.
  Future<ReplayResult> replayOutbox({int count = 10}) async {
    final rows = await _db.outboxDao.lastSent(OutboxKind.event, limit: count);
    final events = await _db.eventsDao.byIds(rows.map((r) => r.ref));
    if (events.isEmpty) {
      _log.info('replay: nothing sent yet');
      return const ReplayResult(sent: 0, stored: 0, duplicates: 0);
    }
    _log.sent('replay ${events.length} sent events');
    try {
      final res = await _api.uploadEvents(events.map(_eventDto).toList());
      _log.ok(
        'server: ${res.stored} new · ${res.duplicates} duplicates ignored',
      );
      _setStatus(_status.copyWith(serverOnline: true));
      return ReplayResult(
        sent: events.length,
        stored: res.stored,
        duplicates: res.duplicates,
      );
    } on ApiException catch (e) {
      _log.warning(
        'replay failed (${e.statusCode ?? 'network'}: ${e.message})',
      );
      if (e.isNetwork) _setStatus(_status.copyWith(serverOnline: false));
      rethrow;
    }
  }

  static EventDto _eventDto(EventRow e) => EventDto(
    eventId: e.eventId,
    deviceId: e.deviceId,
    epoch: e.epoch,
    seq: e.seq,
    deviceTimeMs: e.deviceTimeMs,
    correctedTimeMs: e.correctedTimeMs,
    kind: e.kind,
  );

  void _setStatus(OutboxStatus s) {
    if (s == _status) return;
    _status = s;
    if (!_statusCtrl.isClosed) _statusCtrl.add(s);
  }

  Future<void> dispose() async {
    await stop();
    try {
      await _drainFuture;
    } on Object {
      // ignore
    }
    await _statusCtrl.close();
  }
}
