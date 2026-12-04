import 'package:drift/drift.dart';

import 'daos.dart';
import 'tables.dart';

export 'daos.dart';
export 'tables.dart';

part 'app_database.g.dart';

/// The phone's local store (CLAUDE.md §11). Opened over SQLCipher in the app
/// (see `connection.dart`); tests use `NativeDatabase.memory()`.
@DriftDatabase(
  tables: [
    Events,
    DeviceStates,
    Sessions,
    Checkins,
    Consents,
    Outbox,
    SyncLog,
    SyncHistory,
  ],
  daos: [
    EventsDao,
    DeviceStateDao,
    OutboxDao,
    SyncLogDao,
    SyncHistoryDao,
    PauseDao,
    ConsentsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Fast lookups for the sync cursor and the outbox loop.
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_events_dev_epoch_seq ON events (device_id, epoch, seq)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_events_corrected ON events (corrected_time_ms)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_outbox_due ON outbox (sent_at_ms, next_try_at_ms)',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Deletes every row (account deletion, §10.17). The file and its key stay so
  /// the open connection remains usable for a fresh invite in the same run.
  Future<void> wipeAll() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}
