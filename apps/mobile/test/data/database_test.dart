import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  final key = List.filled(64, 'a').join();
  final otherKey = List.filled(64, 'b').join();

  group('SQLCipher (§6.1)', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('onda-db'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('database file is encrypted with the 32-byte key', () async {
      final opened = await openEncryptedDatabase(
        name: 'onda',
        keyHex: key,
        keyIsNew: true,
        directory: () async => dir,
      );
      expect(opened.encrypted, isTrue);
      expect(opened.cipherVersion, contains('community'));
      await opened.db.syncLogDao.add(1, 'info', 'secret moment text');
      await opened.db.close();

      final bytes = File('${dir.path}/onda.sqlite').readAsBytesSync();
      expect(
        latin1.decode(bytes.sublist(0, 15), allowInvalid: true),
        isNot('SQLite format 3'),
      );
      expect(
        latin1.decode(bytes, allowInvalid: true),
        isNot(contains('secret moment text')),
      );

      final again = await openEncryptedDatabase(
        name: 'onda',
        keyHex: key,
        keyIsNew: false,
        directory: () async => dir,
      );
      expect(
        (await again.db.syncLogDao.recent(5)).single.body,
        'secret moment text',
      );
      await again.db.close();
    });

    test(
      'a file that cannot be decrypted is replaced instead of bricking the app',
      () async {
        final a = await openEncryptedDatabase(
          name: 'onda',
          keyHex: key,
          keyIsNew: true,
          directory: () async => dir,
        );
        await a.db.syncLogDao.add(1, 'info', 'x');
        await a.db.close();
        final b = await openEncryptedDatabase(
          name: 'onda',
          keyHex: otherKey,
          keyIsNew: false,
          directory: () async => dir,
        );
        expect(await b.db.syncLogDao.recent(5), isEmpty);
        await b.db.close();
      },
    );
  });

  group('tables and DAOs (§11)', () {
    late AppDatabase db;
    setUp(() => db = openMemoryDatabase());
    tearDown(() => db.close());

    test('exactly the §11 tables + outbox', () {
      expect(db.allTables.map((t) => t.actualTableName).toSet(), {
        'events',
        'device_state',
        'sessions',
        'checkins',
        'consents',
        'outbox',
        'sync_log',
        'sync_history',
      });
    });

    EventsCompanion e(String id, int seq) => EventsCompanion.insert(
      eventId: id,
      deviceId: 'VW-01',
      epoch: 1,
      seq: seq,
      deviceTimeMs: 1,
      correctedTimeMs: 2,
      receivedAtMs: 3,
    );

    test(
      'insertWithOutbox: ON CONFLICT DO NOTHING, outbox only when inserted',
      () async {
        expect(await db.eventsDao.insertWithOutbox(e('a', 1), 10), isTrue);
        expect(await db.eventsDao.insertWithOutbox(e('a', 1), 11), isFalse);
        expect(await db.eventsDao.count(), 1);
        final outbox = await db.outboxDao.all();
        expect(outbox.single.kind, 'event');
        expect(outbox.single.ref, 'a');
        expect(outbox.single.nextTryAtMs, 10);
        expect((await db.eventsDao.byId('a'))!.handled, 'none');
      },
    );

    test('seqsAfter / maxSeq', () async {
      for (final (id, s) in [('a', 3), ('b', 1), ('c', 2)]) {
        await db.eventsDao.insertWithOutbox(e(id, s), 0);
      }
      expect(await db.eventsDao.seqsAfter('VW-01', 1, 1), [2, 3]);
      expect(await db.eventsDao.maxSeq('VW-01', 1), 3);
      expect(await db.eventsDao.maxSeq('VW-01', 2), isNull);
    });

    test('outbox counts: waiting, parked, sent', () async {
      for (var i = 0; i < 4; i++) {
        await db.outboxDao.enqueue('event', 'r$i', 0);
      }
      final rows = await db.outboxDao.all();
      await db.outboxDao.markSent([rows[0].id], 5);
      await db.outboxDao.park([rows[1].id], attempts: 1, error: '400');
      final c = await db.outboxDao.watchCounts().first;
      expect((c.waiting, c.parked, c.sent), (2, 1, 1));
      expect(await db.outboxDao.due(0), hasLength(2));
    });

    test('wipeAll empties every table', () async {
      await db.eventsDao.insertWithOutbox(e('a', 1), 0);
      await db.syncLogDao.add(1, 'info', 'x');
      await db.syncHistoryDao.add(1, 3);
      await db.wipeAll();
      expect(await db.eventsDao.count(), 0);
      expect(await db.outboxDao.all(), isEmpty);
      expect(await db.syncLogDao.recent(10), isEmpty);
    });
  });
}
