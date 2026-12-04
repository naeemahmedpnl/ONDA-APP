import 'package:drift/drift.dart';

import 'app_database.dart';

part 'daos.g.dart';

/// Outbox kinds (§6.7).
abstract final class OutboxKind {
  static const event = 'event';
  static const session = 'session';
  static const checkin = 'checkin';
  static const consent = 'consent';
}

/// Values of `events.handled`.
abstract final class Handled {
  static const none = 'none';
  static const opened = 'opened';
  static const skipped = 'skipped';
}

/// Values of `events.source`.
abstract final class EventSource {
  static const live = 'live';
  static const catchup = 'catchup';
  static const demo = 'demo';
}

Future<void> _enqueue(
  DatabaseConnectionUser db,
  $OutboxTable outbox,
  String kind,
  String ref,
  int nowMs,
) {
  return db
      .into(outbox)
      .insert(
        OutboxCompanion.insert(
          kind: kind,
          ref: ref,
          createdAtMs: nowMs,
          nextTryAtMs: Value(nowMs),
        ),
      );
}

@DriftAccessor(tables: [Events, Outbox])
class EventsDao extends DatabaseAccessor<AppDatabase> with _$EventsDaoMixin {
  EventsDao(super.db);

  /// Inserts the event and, only if it was new, its outbox row — in ONE
  /// transaction, so an event is never committed without its upload job and
  /// a duplicate never creates a second job (§6.6).
  ///
  /// Returns true when the event was inserted, false when it already existed.
  Future<bool> insertWithOutbox(EventsCompanion row, int nowMs) {
    return transaction(() async {
      // INSERT … ON CONFLICT(event_id) DO NOTHING RETURNING *
      final inserted = await into(events).insertReturningOrNull(
        row,
        onConflict: DoNothing(target: [events.eventId]),
      );
      if (inserted == null) return false;
      await _enqueue(this, outbox, OutboxKind.event, inserted.eventId, nowMs);
      return true;
    });
  }

  /// Seqs stored for (device, epoch) above [afterSeq], ascending.
  Future<List<int>> seqsAfter(String deviceId, int epoch, int afterSeq) {
    final q = selectOnly(events)
      ..addColumns([events.seq])
      ..where(
        events.deviceId.equals(deviceId) &
            events.epoch.equals(epoch) &
            events.seq.isBiggerThanValue(afterSeq),
      )
      ..orderBy([OrderingTerm.asc(events.seq)]);
    return q.map((r) => r.read(events.seq)!).get();
  }

  /// Highest stored seq for (device, epoch), or null.
  Future<int?> maxSeq(String deviceId, int epoch) async {
    final m = events.seq.max();
    final q = selectOnly(events)
      ..addColumns([m])
      ..where(events.deviceId.equals(deviceId) & events.epoch.equals(epoch));
    return (await q.getSingle()).read(m);
  }

  Future<EventRow?> byId(String eventId) => (select(
    events,
  )..where((e) => e.eventId.equals(eventId))).getSingleOrNull();

  Future<List<EventRow>> byIds(Iterable<String> ids) =>
      (select(events)..where((e) => e.eventId.isIn(ids))).get();

  Future<List<EventRow>> all() =>
      (select(events)..orderBy([(e) => OrderingTerm.asc(e.seq)])).get();

  Stream<EventRow?> watchById(String eventId) => (select(
    events,
  )..where((e) => e.eventId.equals(eventId))).watchSingleOrNull();

  /// Events whose corrected time falls in [fromMs, toMs), newest first.
  Stream<List<EventRow>> watchCorrectedBetween(int fromMs, int toMs) =>
      (select(events)
            ..where((e) => e.correctedTimeMs.isBetweenValues(fromMs, toMs - 1))
            ..orderBy([(e) => OrderingTerm.desc(e.correctedTimeMs)]))
          .watch();

  /// Newest live/demo event not yet opened or skipped with corrected time ≥ [sinceMs].
  Stream<EventRow?> watchLatestUnhandledLive(int sinceMs) =>
      (select(events)
            ..where(
              (e) =>
                  e.handled.equals(Handled.none) &
                  e.source.isIn([EventSource.live, EventSource.demo]) &
                  e.correctedTimeMs.isBiggerOrEqualValue(sinceMs),
            )
            ..orderBy([(e) => OrderingTerm.desc(e.correctedTimeMs)])
            ..limit(1))
          .watchSingleOrNull();

  Future<void> setHandled(String eventId, String handled) =>
      (update(events)..where((e) => e.eventId.equals(eventId))).write(
        EventsCompanion(handled: Value(handled)),
      );

  Future<int> count() async {
    final c = events.eventId.count();
    final q = selectOnly(events)..addColumns([c]);
    return (await q.getSingle()).read(c) ?? 0;
  }
}

@DriftAccessor(tables: [DeviceStates])
class DeviceStateDao extends DatabaseAccessor<AppDatabase>
    with _$DeviceStateDaoMixin {
  DeviceStateDao(super.db);

  Future<DeviceStateRow?> get(String deviceId) => (select(
    deviceStates,
  )..where((d) => d.deviceId.equals(deviceId))).getSingleOrNull();

  Stream<DeviceStateRow?> watch(String deviceId) => (select(
    deviceStates,
  )..where((d) => d.deviceId.equals(deviceId))).watchSingleOrNull();

  /// Creates the row if missing; returns the stored row.
  Future<DeviceStateRow> ensure(String deviceId, {int epoch = 0}) async {
    await into(deviceStates).insert(
      DeviceStatesCompanion.insert(deviceId: deviceId, epoch: Value(epoch)),
      mode: InsertMode.insertOrIgnore,
    );
    return (await get(deviceId))!;
  }

  Future<void> patch(String deviceId, DeviceStatesCompanion values) async {
    await ensure(deviceId);
    await (update(
      deviceStates,
    )..where((d) => d.deviceId.equals(deviceId))).write(values);
  }

  Future<void> setCursor(
    String deviceId, {
    required int epoch,
    required int lastAckedSeq,
  }) => patch(
    deviceId,
    DeviceStatesCompanion(
      epoch: Value(epoch),
      lastAckedSeq: Value(lastAckedSeq),
    ),
  );
}

/// Due/parked counts for the outbox status (sync log grid, "2 waiting").
class OutboxCounts {
  const OutboxCounts({
    required this.waiting,
    required this.parked,
    required this.sent,
  });
  final int waiting;
  final int parked;
  final int sent;

  @override
  bool operator ==(Object other) =>
      other is OutboxCounts &&
      other.waiting == waiting &&
      other.parked == parked &&
      other.sent == sent;

  @override
  int get hashCode => Object.hash(waiting, parked, sent);
}

@DriftAccessor(tables: [Outbox])
class OutboxDao extends DatabaseAccessor<AppDatabase> with _$OutboxDaoMixin {
  OutboxDao(super.db);

  Future<void> enqueue(String kind, String ref, int nowMs) =>
      _enqueue(this, outbox, kind, ref, nowMs);

  /// Unsent, not parked, due rows — oldest first.
  Future<List<OutboxRow>> due(int nowMs, {int limit = 50}) =>
      (select(outbox)
            ..where(
              (o) =>
                  o.sentAtMs.isNull() &
                  o.nextTryAtMs.isNotNull() &
                  o.nextTryAtMs.isSmallerOrEqualValue(nowMs),
            )
            ..orderBy([(o) => OrderingTerm.asc(o.id)])
            ..limit(limit))
          .get();

  /// Earliest next_try_at among waiting rows (null if none).
  Future<int?> nextDueAt() async {
    final m = outbox.nextTryAtMs.min();
    final q = selectOnly(outbox)
      ..addColumns([m])
      ..where(outbox.sentAtMs.isNull() & outbox.nextTryAtMs.isNotNull());
    return (await q.getSingle()).read(m);
  }

  Future<void> markSent(Iterable<int> ids, int nowMs) =>
      (update(outbox)..where((o) => o.id.isIn(ids))).write(
        OutboxCompanion(sentAtMs: Value(nowMs), lastError: const Value(null)),
      );

  Future<void> markRetry(
    int id, {
    required int attempts,
    required int nextTryAtMs,
    required String error,
  }) => (update(outbox)..where((o) => o.id.equals(id))).write(
    OutboxCompanion(
      attempts: Value(attempts),
      nextTryAtMs: Value(nextTryAtMs),
      lastError: Value(error),
    ),
  );

  /// 4xx: the server will never accept this as-is; stop retrying.
  Future<void> park(
    Iterable<int> ids, {
    required int attempts,
    required String error,
  }) => (update(outbox)..where((o) => o.id.isIn(ids))).write(
    OutboxCompanion(
      attempts: Value(attempts),
      nextTryAtMs: const Value(null),
      lastError: Value(error),
    ),
  );

  Future<List<OutboxRow>> all() =>
      (select(outbox)..orderBy([(o) => OrderingTerm.asc(o.id)])).get();

  /// The last [limit] events that were uploaded (for Replay outbox).
  Future<List<OutboxRow>> lastSent(String kind, {int limit = 10}) =>
      (select(outbox)
            ..where((o) => o.kind.equals(kind) & o.sentAtMs.isNotNull())
            ..orderBy([
              (o) => OrderingTerm.desc(o.sentAtMs),
              (o) => OrderingTerm.desc(o.id),
            ])
            ..limit(limit))
          .get();

  Stream<OutboxCounts> watchCounts() {
    return customSelect(
      'SELECT '
      'SUM(CASE WHEN sent_at_ms IS NULL AND next_try_at_ms IS NOT NULL THEN 1 ELSE 0 END) AS waiting, '
      'SUM(CASE WHEN sent_at_ms IS NULL AND next_try_at_ms IS NULL THEN 1 ELSE 0 END) AS parked, '
      'SUM(CASE WHEN sent_at_ms IS NOT NULL THEN 1 ELSE 0 END) AS sent '
      'FROM outbox',
      readsFrom: {outbox},
    ).watchSingle().map(
      (r) => OutboxCounts(
        waiting: r.read<int?>('waiting') ?? 0,
        parked: r.read<int?>('parked') ?? 0,
        sent: r.read<int?>('sent') ?? 0,
      ),
    );
  }
}

@DriftAccessor(tables: [SyncLog])
class SyncLogDao extends DatabaseAccessor<AppDatabase> with _$SyncLogDaoMixin {
  SyncLogDao(super.db);

  Future<void> add(int atMs, String dir, String text) =>
      into(syncLog)
          .insert(SyncLogCompanion.insert(atMs: atMs, dir: dir, body: text));

  /// Keeps only the newest [keep] rows (§11: keep 200).
  Future<void> trim(int keep) => customStatement(
    'DELETE FROM sync_log WHERE id NOT IN (SELECT id FROM sync_log ORDER BY id DESC LIMIT ?)',
    [keep],
  );

  /// Oldest → newest.
  Future<List<SyncLogRow>> recent(int limit) async {
    final rows =
        await (select(syncLog)
              ..orderBy([(l) => OrderingTerm.desc(l.id)])
              ..limit(limit))
            .get();
    return rows.reversed.toList();
  }
}

@DriftAccessor(tables: [SyncHistory])
class SyncHistoryDao extends DatabaseAccessor<AppDatabase>
    with _$SyncHistoryDaoMixin {
  SyncHistoryDao(super.db);

  Future<void> add(int atMs, int count) =>
      into(syncHistory)
          .insert(SyncHistoryCompanion.insert(atMs: atMs, count: count));

  /// Newest first.
  Stream<List<SyncHistoryRow>> watchRecent({int limit = 3}) =>
      (select(syncHistory)
            ..orderBy([
              (h) => OrderingTerm.desc(h.atMs),
              (h) => OrderingTerm.desc(h.id),
            ])
            ..limit(limit))
          .watch();
}

@DriftAccessor(tables: [Sessions, Checkins, Outbox])
class PauseDao extends DatabaseAccessor<AppDatabase> with _$PauseDaoMixin {
  PauseDao(super.db);

  /// Session + outbox job in one transaction. Idempotent by session_id.
  Future<void> insertSession(SessionsCompanion row, int nowMs) =>
      transaction(() async {
        final inserted = await into(sessions).insertReturningOrNull(
          row,
          onConflict: DoNothing(target: [sessions.sessionId]),
        );
        if (inserted != null) {
          await _enqueue(
            this,
            outbox,
            OutboxKind.session,
            inserted.sessionId,
            nowMs,
          );
        }
      });

  /// Check-in + outbox job in one transaction. Idempotent by checkin_id.
  Future<void> insertCheckin(CheckinsCompanion row, int nowMs) =>
      transaction(() async {
        final inserted = await into(checkins).insertReturningOrNull(
          row,
          onConflict: DoNothing(target: [checkins.checkinId]),
        );
        if (inserted != null) {
          await _enqueue(
            this,
            outbox,
            OutboxKind.checkin,
            inserted.checkinId,
            nowMs,
          );
        }
      });

  Future<SessionRow?> sessionById(String id) => (select(
    sessions,
  )..where((s) => s.sessionId.equals(id))).getSingleOrNull();

  Future<CheckinRow?> checkinById(String id) => (select(
    checkins,
  )..where((c) => c.checkinId.equals(id))).getSingleOrNull();

  Stream<List<SessionRow>> watchSessionsStartedBetween(int fromMs, int toMs) =>
      (select(sessions)
            ..where((s) => s.startedAtMs.isBetweenValues(fromMs, toMs - 1))
            ..orderBy([(s) => OrderingTerm.desc(s.startedAtMs)]))
          .watch();

  Stream<List<CheckinRow>> watchCheckinsBetween(int fromMs, int toMs) =>
      (select(
        checkins,
      )..where((c) => c.atMs.isBetweenValues(fromMs, toMs - 1))).watch();
}

@DriftAccessor(tables: [Consents, Outbox])
class ConsentsDao extends DatabaseAccessor<AppDatabase>
    with _$ConsentsDaoMixin {
  ConsentsDao(super.db);

  /// Append-only consent history + outbox job, one transaction.
  Future<int> record({
    required String purpose,
    required String version,
    required bool granted,
    required int atMs,
  }) {
    return transaction(() async {
      final id = await into(consents).insert(
        ConsentsCompanion.insert(
          purpose: purpose,
          version: version,
          granted: granted,
          atMs: atMs,
        ),
      );
      await _enqueue(this, outbox, OutboxKind.consent, '$id', atMs);
      return id;
    });
  }

  Future<ConsentRow?> byId(int id) =>
      (select(consents)..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Newest first.
  Stream<List<ConsentRow>> watchHistory() =>
      (select(consents)..orderBy([
            (c) => OrderingTerm.desc(c.atMs),
            (c) => OrderingTerm.desc(c.id),
          ]))
          .watch();
}
