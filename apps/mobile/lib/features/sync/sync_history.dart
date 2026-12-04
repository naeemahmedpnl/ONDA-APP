import '../../data/db/app_database.dart';

/// One "Recent syncs" row on screen 35: "Today, 09:21 — 47 moments".
class SyncHistoryEntry {
  const SyncHistoryEntry({required this.at, required this.count});
  final DateTime at;

  /// New events stored by that catch-up batch.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is SyncHistoryEntry && other.at == at && other.count == count;

  @override
  int get hashCode => Object.hash(at, count);
}

/// Read side of `sync_history` (written by the SyncEngine on SYNC_DONE).
class SyncHistoryRepository {
  SyncHistoryRepository(this._db);
  final AppDatabase _db;

  /// Newest first (default 3, as on screen 35).
  Stream<List<SyncHistoryEntry>> watchRecent({int limit = 3}) => _db
      .syncHistoryDao
      .watchRecent(limit: limit)
      .map(
        (rows) => rows
            .map(
              (r) => SyncHistoryEntry(
                at: DateTime.fromMillisecondsSinceEpoch(r.atMs),
                count: r.count,
              ),
            )
            .toList(),
      );
}
