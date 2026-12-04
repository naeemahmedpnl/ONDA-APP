import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/features/device/domain/messages.dart';
import 'package:onda_pilot/features/moments/domain/moment.dart';
import 'package:onda_pilot/features/sync/sync_engine.dart';
import 'package:onda_pilot/features/sync/time_correction.dart';

/// SyncEngine (§6.6) in isolation, under fake time so the 300 ms ACK debounce
/// and the 2 s gap retry are checked exactly. The "wire" records what the
/// engine sends to the wearable.
void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  final t0 = DateTime(2026, 12, 1, 14, 30);

  late AppDatabase db;
  late SyncLogger log;
  late TimeCorrection time;
  late SyncEngine engine;
  late List<PhoneMessage> sent;
  late List<MomentNoticed> moments;
  // Rows present in the DB at the moment each ACK was sent.
  late List<List<int>> committedAtAck;

  Future<void> sendFn(PhoneMessage m) async {
    if (m is AckMsg) {
      committedAtAck.add(await db.eventsDao.seqsAfter('VW-01', m.epoch, 0));
    }
    sent.add(m);
  }

  List<AckMsg> acks() => sent.whereType<AckMsg>().toList();
  List<ReqSinceMsg> reqs() => sent.whereType<ReqSinceMsg>().toList();
  List<String> lines() => log.entries.map((e) => e.text).toList();

  EventMsg ev(int seq, {String? id, int epoch = 1, int? deviceTimeMs}) =>
      EventMsg(
        eventId: id ?? 'e$epoch-$seq',
        epoch: epoch,
        seq: seq,
        deviceTimeMs: deviceTimeMs ?? clock.now().millisecondsSinceEpoch,
      );

  /// Runs [body] in fake time starting at [t0], after attaching the engine to
  /// VW-01 (epoch 1).
  void fake(
    Future<void> Function(FakeAsync async) body, {
    Duration ackDebounce = const Duration(milliseconds: 300),
    int epoch = 1,
  }) {
    fakeAsync((async) {
      db = openMemoryDatabase();
      log = SyncLogger(dao: db.syncLogDao);
      time = TimeCorrection(log: log);
      engine = SyncEngine(
        db: db,
        log: log,
        time: time,
        ackDebounce: ackDebounce,
      );
      sent = [];
      moments = [];
      committedAtAck = [];
      engine.moments.listen(moments.add);
      var done = false;
      Object? error;
      StackTrace? stack;
      () async {
        await engine.attach('VW-01', sendFn);
        await engine.onAdvert(
          AdvertMsg(
            deviceId: 'VW-01',
            name: 'n',
            firmware: 'f',
            battery: 80,
            bonded: true,
            epoch: epoch,
          ),
        );
        await body(async);
      }().then(
        (_) {
          done = true;
        },
        onError: (Object e, StackTrace st) {
          error = e;
          stack = st;
          done = true;
        },
      );
      var guard = 0;
      while (!done && guard++ < 100000) {
        async.elapse(const Duration(milliseconds: 1));
      }
      if (error != null) Error.throwWithStackTrace(error!, stack!);
      expect(done, isTrue, reason: 'test body finished');
    }, initialTime: t0);
  }

  Future<void> settle(FakeAsync async, [Duration d = Duration.zero]) async {
    await Future<void>.delayed(d);
    await engine.idle;
  }

  group('ACK rules', () {
    test(
      'live events are acknowledged once, 300 ms after the last (debounce)',
      () {
        fake((async) async {
          for (final s in [1, 2, 3]) {
            await engine.onEvent(ev(s));
            await settle(async, const Duration(milliseconds: 100));
          }
          expect(acks(), isEmpty, reason: 'debounce still running');
          await settle(async, const Duration(milliseconds: 250));
          expect(acks().map((a) => (a.upToSeq, a.epoch)), [(3, 1)]);
          expect((await db.deviceStateDao.get('VW-01'))!.lastAckedSeq, 3);
        });
      },
    );

    test('never ACK before commit: every acked seq was already in the DB', () {
      fake((async) async {
        engine.onEvent(ev(1));
        engine.onEvent(ev(2));
        await engine.requestSince();
        engine.onEvent(ev(3));
        engine.onSyncDone(SyncDoneMsg(lastSeq: 3));
        await settle(async, const Duration(seconds: 1));
        expect(acks(), isNotEmpty);
        for (var i = 0; i < acks().length; i++) {
          final upTo = acks()[i].upToSeq;
          expect(
            committedAtAck[i],
            containsAll(List.generate(upTo, (j) => j + 1)),
          );
        }
      });
    });

    test('SYNC_DONE acknowledges immediately (no debounce)', () {
      fake((async) async {
        await engine.requestSince(expected: 3);
        expect(reqs().single.afterSeq, 0);
        for (final s in [1, 2, 3]) {
          await engine.onEvent(ev(s));
        }
        await engine.onSyncDone(SyncDoneMsg(lastSeq: 3));
        expect(acks().map((a) => a.upToSeq), [3]);
        expect(engine.currentProgress.syncing, isFalse);
        expect(engine.currentProgress.lastBatchNew, 3);
        await settle(async, const Duration(seconds: 1));
        expect(acks(), hasLength(1), reason: 'debounced ACK was cancelled');
      });
    });

    test('ACK never deletes local events', () {
      fake((async) async {
        for (final s in [1, 2]) {
          await engine.onEvent(ev(s));
        }
        await settle(async, const Duration(seconds: 1));
        expect(acks().single.upToSeq, 2);
        expect(await db.eventsDao.count(), 2);
        expect((await db.outboxDao.all()).length, 2);
      });
    });
  });

  group('out of order, duplicates, gaps', () {
    test(
      'out of order (2 before 1): both saved, one ACK up to 2, no re-request',
      () {
        fake((async) async {
          await engine.onEvent(ev(2));
          await engine.onEvent(ev(1));
          await settle(async, const Duration(seconds: 3));
          expect(acks().map((a) => a.upToSeq), [2]);
          expect(reqs(), isEmpty);
          expect((await db.eventsDao.all()).map((e) => e.seq), [1, 2]);
        });
      },
    );

    test('duplicates are ignored: one row, one outbox job, logged', () {
      fake((async) async {
        await engine.onEvent(ev(1, id: 'same'));
        await engine.onEvent(ev(1, id: 'same'));
        await engine.onEvent(ev(1, id: 'same'));
        await settle(async, const Duration(seconds: 1));
        expect(await db.eventsDao.count(), 1);
        expect((await db.outboxDao.all()).map((o) => o.ref), ['same']);
        expect(
          lines().where((l) => l == 'duplicate ignored seq=1'),
          hasLength(2),
        );
        expect(acks().map((a) => a.upToSeq), [1]);
        expect(
          moments,
          hasLength(1),
          reason: 'a duplicate is never a second moment',
        );
      });
    });

    test(
      'gap (1, 3): ACK 1 only; after 2 s REQ_SINCE(1); gap filled → ACK 3',
      () {
        fake((async) async {
          await engine.onEvent(ev(1));
          await engine.onEvent(ev(3));
          await settle(async, const Duration(milliseconds: 400));
          expect(acks().map((a) => a.upToSeq), [
            1,
          ], reason: 'never ACK past a hole');
          expect(reqs(), isEmpty);

          // The retry timer starts with that ACK (≈300 ms) and waits 2 s.
          await settle(async, const Duration(milliseconds: 1800));
          expect(reqs(), isEmpty, reason: 'waits 2 s for a late frame');
          await settle(async, const Duration(milliseconds: 300));
          expect(reqs().single.afterSeq, 1);
          expect(lines(), contains('gap after seq=1, asking again'));

          // The wearable resends everything after 1.
          await engine.onEvent(ev(2));
          await engine.onEvent(ev(3));
          await engine.onSyncDone(SyncDoneMsg(lastSeq: 3));
          expect(acks().map((a) => a.upToSeq), [1, 3]);
          expect(await db.eventsDao.count(), 3);
          await settle(async, const Duration(seconds: 5));
          expect(
            reqs(),
            hasLength(1),
            reason: 'no further re-requests once contiguous',
          );
        });
      },
    );

    test('late frame within 2 s closes the gap without re-requesting', () {
      fake((async) async {
        await engine.onEvent(ev(1));
        await engine.onEvent(ev(3));
        await settle(async, const Duration(milliseconds: 500));
        await engine.onEvent(ev(2));
        await settle(async, const Duration(seconds: 3));
        expect(acks().map((a) => a.upToSeq), [1, 3]);
        expect(reqs(), isEmpty);
      });
    });

    test('catch-up batch above the cursor (older seqs freed long ago) still gets acknowledged', () {
      fake((async) async {
        await engine.requestSince();
        for (final s in [10, 11, 12]) {
          await engine.onEvent(ev(s));
        }
        await engine.onSyncDone(SyncDoneMsg(lastSeq: 12));
        expect(acks().map((a) => a.upToSeq), [12]);
        expect(
          lines(),
          contains('seq 1–9 no longer on the wearable, skipping'),
        );
      });
    });

    test('an interrupted batch (no SYNC_DONE) never jumps the cursor', () {
      fake((async) async {
        await engine.requestSince();
        await engine.onEvent(ev(10));
        await settle(async, const Duration(seconds: 1));
        expect(acks(), isEmpty);
      });
    });
  });

  group('crash before ACK', () {
    test('detach after commit but before the debounce → no ACK; resend is deduped and acked', () {
      fake((async) async {
        for (final s in [1, 2, 3]) {
          await engine.onEvent(ev(s));
        }
        engine.detach(); // link died / app killed before the 300 ms ACK
        await settle(async, const Duration(seconds: 3));
        expect(acks(), isEmpty);
        expect((await db.deviceStateDao.get('VW-01'))!.lastAckedSeq, 0);

        // "Restart": a fresh engine on the same database.
        final engine2 = SyncEngine(db: db, log: log, time: time);
        await engine2.attach('VW-01', sendFn);
        await engine2.requestSince();
        expect(
          reqs().last.afterSeq,
          0,
          reason: 'asks again from the persisted cursor',
        );
        for (final s in [1, 2, 3, 4]) {
          await engine2.onEvent(ev(s));
        }
        await engine2.onSyncDone(SyncDoneMsg(lastSeq: 4));
        expect(acks().map((a) => a.upToSeq), [4]);
        expect((await db.eventsDao.all()).map((e) => e.seq), [1, 2, 3, 4]);
        expect((await db.outboxDao.all()).map((o) => o.ref), [
          'e1-1',
          'e1-2',
          'e1-3',
          'e1-4',
        ]);
        expect(
          lines().where((l) => l.startsWith('duplicate ignored')),
          hasLength(3),
        );
      });
    });

    test('a failing ACK send does not move the cursor', () {
      fake((async) async {
        await engine.attach('VW-01', (m) async {
          if (m is AckMsg) throw StateError('socket closed');
          sent.add(m);
        });
        await engine.onEvent(ev(1));
        await settle(async, const Duration(seconds: 1));
        expect((await db.deviceStateDao.get('VW-01'))!.lastAckedSeq, 0);
      });
    });
  });

  group('epoch', () {
    test('higher epoch in ADVERT resets the cursor, logs "wearable reset", keeps old rows', () {
      fake((async) async {
        for (final s in [1, 2]) {
          await engine.onEvent(ev(s));
        }
        await settle(async, const Duration(seconds: 1));
        expect(engine.lastAckedSeq, 2);

        await engine.onAdvert(
          AdvertMsg(
            deviceId: 'VW-01',
            name: 'n',
            firmware: 'f',
            battery: 80,
            bonded: false,
            epoch: 2,
          ),
        );
        expect(engine.epoch, 2);
        expect(engine.lastAckedSeq, 0);
        expect(
          lines().any((l) => l.startsWith('wearable reset (epoch 1 → 2)')),
          isTrue,
        );

        await engine.requestSince();
        expect((reqs().last.afterSeq, reqs().last.epoch), (0, 2));
        await engine.onEvent(ev(1, epoch: 2));
        await engine.onSyncDone(SyncDoneMsg(lastSeq: 1));
        expect((acks().last.upToSeq, acks().last.epoch), (1, 2));
        // Same seq numbers in two epochs coexist; nothing was deleted.
        expect(await db.eventsDao.count(), 3);
        final row = await db.deviceStateDao.get('VW-01');
        expect((row!.epoch, row.lastAckedSeq), (2, 1));
      });
    });

    test('same epoch keeps the cursor', () {
      fake((async) async {
        await engine.onEvent(ev(1));
        await settle(async, const Duration(seconds: 1));
        await engine.onAdvert(
          AdvertMsg(
            deviceId: 'VW-01',
            name: 'n',
            firmware: 'f',
            battery: 80,
            bonded: true,
            epoch: 1,
          ),
        );
        expect(engine.lastAckedSeq, 1);
      });
    });
  });

  group('moments (5-minute rule, §6.8)', () {
    test('live and recent → MomentNoticed; old live → stored, no moment', () {
      fake((async) async {
        final now = clock.now().millisecondsSinceEpoch;
        await engine.onEvent(
          ev(1, deviceTimeMs: now - const Duration(minutes: 1).inMilliseconds),
        );
        await engine.onEvent(
          ev(2, deviceTimeMs: now - const Duration(minutes: 6).inMilliseconds),
        );
        await engine.onEvent(
          ev(
            3,
            deviceTimeMs:
                now - const Duration(minutes: 4, seconds: 59).inMilliseconds,
          ),
        );
        await settle(async);
        expect(moments.map((m) => m.seq), [1, 3]);
        expect(await db.eventsDao.count(), 3);
      });
    });

    test('catch-up events are never moments, even if recent', () {
      fake((async) async {
        await engine.requestSince();
        await engine.onEvent(ev(1));
        await engine.onSyncDone(SyncDoneMsg(lastSeq: 1));
        expect(moments, isEmpty);
        expect((await db.eventsDao.byId('e1-1'))!.source, 'catchup');
      });
    });

    test('demo events are stored as live demo moments with no ACK', () {
      fake((async) async {
        await engine.ingestDemoEvent(
          ev(1, id: 'demo-1'),
          deviceId: 'VW-01-DEMO',
        );
        await settle(async);
        expect(moments.single.eventId, 'demo-1');
        final row = await db.eventsDao.byId('demo-1');
        expect((row!.source, row.deviceId), ('demo', 'VW-01-DEMO'));
        await settle(async, const Duration(seconds: 1));
        expect(acks(), isEmpty);
      });
    });
  });

  group('clock correction (§6.5)', () {
    test(
      'wearable 2 h behind: corrected time right, both stored, offset logged',
      () {
        fake((async) async {
          final now = clock.now().millisecondsSinceEpoch;
          const twoHours = 2 * 60 * 60 * 1000;
          // HELLO sent at now−100 ms, HELLO_OK back at now; device says now−2 h−3 s.
          final offset = time.onHelloOk(
            helloSentAtMs: now - 100,
            helloOkReceivedAtMs: now,
            deviceNowMs: now - 50 - twoHours - 3000,
          );
          expect(offset, twoHours + 3000);
          expect(lines(), contains('clock offset −2:00:03 corrected'));

          final deviceTime = now - twoHours - 3000 - 10000; // happened 10 s ago
          await engine.onEvent(ev(1, deviceTimeMs: deviceTime));
          await settle(async);
          final row = (await db.eventsDao.byId('e1-1'))!;
          expect(row.deviceTimeMs, deviceTime);
          expect(row.correctedTimeMs, now - 10000);
          expect(
            moments.single.correctedTimeMs,
            now - 10000,
            reason:
                'without correction it would look 2 h old and not be a moment',
          );
        });
      },
    );
  });

  test('sync history: one row per catch-up batch with new events', () {
    fake((async) async {
      await engine.requestSince();
      for (final s in [1, 2]) {
        await engine.onEvent(ev(s));
      }
      await engine.onSyncDone(SyncDoneMsg(lastSeq: 2));
      await engine.requestSince();
      await engine.onSyncDone(SyncDoneMsg(lastSeq: 2)); // nothing new → no row
      // (Not a watch stream: cancelling one escapes fake time.)
      final rows = await db.select(db.syncHistory).get();
      expect(rows.map((r) => r.count), [2]);
      expect((await db.deviceStateDao.get('VW-01'))!.lastSyncedMs, isNotNull);
      expect(lines(), contains('caught up: 2 new · 0 duplicates ignored'));
    });
  });
}
