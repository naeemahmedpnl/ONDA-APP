import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/core/config.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/data/db/connection.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('ring buffer keeps the newest 200, oldest first', () {
    final log = SyncLogger();
    for (var i = 0; i < 250; i++) {
      log.info('line $i');
    }
    expect(log.entries, hasLength(200));
    expect(log.entries.first.text, 'line 50');
    expect(log.entries.last.text, 'line 249');
  });

  test('entries carry dir and time; stream emits snapshots', () async {
    final log = SyncLogger();
    final snapshots = <int>[];
    final sub = log.stream.listen((s) => snapshots.add(s.length));
    log.sent('→ HELLO');
    log.received('← HELLO_OK');
    log.ok('saved event #1');
    log.warning('duplicate ignored seq=1');
    await Future<void>.delayed(Duration.zero);
    expect(log.entries.map((e) => e.dir), [
      LogDir.sent,
      LogDir.received,
      LogDir.ok,
      LogDir.warning,
    ]);
    expect(log.entries.first.atMs, greaterThan(0));
    expect(snapshots.first, 0);
    expect(snapshots.last, 4);
    await sub.cancel();
  });

  test(
    'persisted to sync_log (trimmed to 200) and reloaded after restart',
    () async {
      final db = openMemoryDatabase();
      final log = SyncLogger(dao: db.syncLogDao);
      for (var i = 0; i < 230; i++) {
        log.log(i.isEven ? LogDir.ok : LogDir.warning, 'line $i');
      }
      await log.flush();
      final rows = await db.syncLogDao.recent(1000);
      expect(rows, hasLength(200));
      expect(rows.last.body, 'line 229');

      final reloaded = SyncLogger(dao: db.syncLogDao);
      await reloaded.loadPersisted();
      expect(reloaded.entries, hasLength(200));
      expect(reloaded.entries.first.text, 'line 30');
      expect(reloaded.entries.last.dir, LogDir.warning);
      await db.close();
    },
  );

  test('Config defaults match §3.2', () {
    final c = Config.fromEnvironment();
    expect(c.apiBase, 'http://localhost:3000/v1');
    expect(c.wearableWs, 'ws://localhost:8787/link');
  });
}
