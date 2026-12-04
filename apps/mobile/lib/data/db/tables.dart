import 'package:drift/drift.dart';

// Phone tables, CLAUDE.md §11 (+ outbox per §6.7). Times are stored as
// milliseconds since epoch (UTC) so they compare cheaply and never depend on
// the phone's time zone.

/// Every wearable event the phone has committed. `event_id` is the dedupe key:
/// the same event can arrive many times (live, catch-up, resend after a crash)
/// and is stored once.
@DataClassName('EventRow')
class Events extends Table {
  TextColumn get eventId => text()();
  TextColumn get deviceId => text()();
  IntColumn get epoch => integer()();
  IntColumn get seq => integer()();
  TextColumn get kind =>
      text().withDefault(const Constant('change_detected'))();

  /// The wearable's own clock (may be wrong, kept for audit).
  IntColumn get deviceTimeMs => integer()();

  /// deviceTimeMs + clock offset measured at HELLO_OK (§6.5). Shown everywhere.
  IntColumn get correctedTimeMs => integer()();
  IntColumn get receivedAtMs => integer()();

  /// `live` (sent as it happened), `catchup` (REQ_SINCE batch) or `demo`.
  TextColumn get source => text().withDefault(const Constant('live'))();

  /// none | opened | skipped (what the participant did with the moment).
  TextColumn get handled => text().withDefault(const Constant('none'))();

  @override
  Set<Column> get primaryKey => {eventId};
}

/// One row per wearable the phone has seen. `last_acked_seq` is the sync
/// cursor: everything up to it is committed on the phone and acknowledged.
@DataClassName('DeviceStateRow')
class DeviceStates extends Table {
  @override
  String get tableName => 'device_state';

  TextColumn get deviceId => text()();
  IntColumn get epoch => integer().withDefault(const Constant(0))();
  IntColumn get lastAckedSeq => integer().withDefault(const Constant(0))();
  TextColumn get bondParticipant => text().nullable()();
  TextColumn get lastStatusJson => text().nullable()();
  IntColumn get lastSeenMs => integer().nullable()();

  /// When the last catch-up finished (SYNC_DONE) — drives "Last synced".
  IntColumn get lastSyncedMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {deviceId};
}

@DataClassName('SessionRow')
class Sessions extends Table {
  TextColumn get sessionId => text()();
  TextColumn get momentEventId => text().nullable()();
  IntColumn get startedAtMs => integer()();
  IntColumn get endedAtMs => integer()();
  IntColumn get plannedBreaths => integer()();
  IntColumn get completedBreaths => integer()();
  BoolColumn get endedEarly => boolean()();
  IntColumn get patternInSec => integer()();
  IntColumn get patternOutSec => integer()();

  @override
  Set<Column> get primaryKey => {sessionId};
}

@DataClassName('CheckinRow')
class Checkins extends Table {
  TextColumn get checkinId => text()();
  TextColumn get sessionId => text().nullable()();

  /// better | same | worse | skipped
  TextColumn get answer => text()();
  IntColumn get atMs => integer()();

  @override
  Set<Column> get primaryKey => {checkinId};
}

@DataClassName('ConsentRow')
class Consents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// app | research
  TextColumn get purpose => text()();
  TextColumn get version => text()();
  BoolColumn get granted => boolean()();
  IntColumn get atMs => integer()();
}

/// Durable upload queue (§6.7). A row is *parked* (never retried) when
/// `next_try_at_ms` is null and `sent_at_ms` is null — that happens on 4xx.
@DataClassName('OutboxRow')
class Outbox extends Table {
  @override
  String get tableName => 'outbox';

  IntColumn get id => integer().autoIncrement()();

  /// event | session | checkin | consent
  TextColumn get kind => text()();

  /// Primary key of the referenced row (event_id, session_id, checkin_id, consent id).
  TextColumn get ref => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get nextTryAtMs => integer().nullable()();
  IntColumn get sentAtMs => integer().nullable()();
  TextColumn get lastError => text().nullable()();
}

@DataClassName('SyncLogRow')
class SyncLog extends Table {
  @override
  String get tableName => 'sync_log';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get atMs => integer()();

  /// sent | received | ok | warning | info
  TextColumn get dir => text()();
  TextColumn get body => text().named('text')();
}

@DataClassName('SyncHistoryRow')
class SyncHistory extends Table {
  @override
  String get tableName => 'sync_history';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get atMs => integer()();
  IntColumn get count => integer()();
}
