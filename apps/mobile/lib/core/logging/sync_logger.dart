import 'dart:async';
import 'dart:collection';

import 'package:clock/clock.dart';

import '../../data/db/app_database.dart';

/// Colour class of a sync-log line (§10.14): sent `→`, received `←`,
/// ok, warning, info.
enum LogDir { sent, received, ok, warning, info }

class SyncLogEntry {
  const SyncLogEntry({
    required this.atMs,
    required this.dir,
    required this.text,
  });
  final int atMs;
  final LogDir dir;
  final String text;

  DateTime get at => DateTime.fromMillisecondsSinceEpoch(atMs);

  @override
  String toString() => '${dir.name}: $text';
}

/// The demo's sync log: a 200-line ring buffer kept in memory for the UI and
/// mirrored to the `sync_log` table (trimmed to 200) so it survives restarts.
///
/// Logging is synchronous for callers; DB writes are queued in order on a
/// private future chain so a burst of lines never reorders or blocks sync.
class SyncLogger {
  SyncLogger({this._dao, this.capacity = 200});

  final SyncLogDao? _dao;
  final int capacity;
  final _entries = ListQueue<SyncLogEntry>();
  final _entryCtrl = StreamController<SyncLogEntry>.broadcast(sync: true);
  final _listCtrl = StreamController<List<SyncLogEntry>>.broadcast();
  Future<void> _writes = Future.value();
  int _sinceTrim = 0;

  /// Snapshot, oldest first.
  List<SyncLogEntry> get entries => List.unmodifiable(_entries);

  /// Every new line as it is logged.
  Stream<SyncLogEntry> get onEntry => _entryCtrl.stream;

  /// Full snapshot (oldest first) after every change; starts with the
  /// current one (taken at listen time).
  Stream<List<SyncLogEntry>> get stream {
    late final StreamController<List<SyncLogEntry>> c;
    StreamSubscription<List<SyncLogEntry>>? sub;
    c = StreamController<List<SyncLogEntry>>(
      onListen: () {
        c.add(entries);
        sub = _listCtrl.stream.listen(c.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  /// Loads the persisted lines (call once at start-up).
  Future<void> loadPersisted() async {
    final dao = _dao;
    if (dao == null) return;
    final rows = await dao.recent(capacity);
    final loaded = rows.map(
      (r) => SyncLogEntry(
        atMs: r.atMs,
        dir: LogDir.values.firstWhere(
          (d) => d.name == r.dir,
          orElse: () => LogDir.info,
        ),
        text: r.body,
      ),
    );
    final current = _entries.toList();
    _entries
      ..clear()
      ..addAll(loaded)
      ..addAll(current);
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
    _listCtrl.add(entries);
  }

  void sent(String text) => log(LogDir.sent, text);
  void received(String text) => log(LogDir.received, text);
  void ok(String text) => log(LogDir.ok, text);
  void warning(String text) => log(LogDir.warning, text);
  void info(String text) => log(LogDir.info, text);

  void log(LogDir dir, String text) {
    final e = SyncLogEntry(
      atMs: clock.now().millisecondsSinceEpoch,
      dir: dir,
      text: text,
    );
    _entries.addLast(e);
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
    if (!_entryCtrl.isClosed) _entryCtrl.add(e);
    if (!_listCtrl.isClosed) _listCtrl.add(entries);
    final dao = _dao;
    if (dao != null) {
      _writes = _writes.then((_) async {
        try {
          await dao.add(e.atMs, e.dir.name, e.text);
          if (++_sinceTrim >= 20) {
            _sinceTrim = 0;
            await dao.trim(capacity);
          }
        } on Object {
          // Logging must never break sync (e.g. DB closed during shutdown).
        }
      });
    }
  }

  /// Wipes memory (account deletion — the table is wiped with the DB).
  void clear() {
    _entries.clear();
    _listCtrl.add(entries);
  }

  /// Waits for queued DB writes (tests, shutdown).
  Future<void> flush() async {
    await _writes;
    final dao = _dao;
    if (dao != null) {
      try {
        await dao.trim(capacity);
      } on Object {
        // ignore
      }
    }
  }

  Future<void> dispose() async {
    await flush();
    await _entryCtrl.close();
    await _listCtrl.close();
  }
}
