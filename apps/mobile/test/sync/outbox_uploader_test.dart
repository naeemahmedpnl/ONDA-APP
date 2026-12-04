import 'dart:async';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/data/api/api_client.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/features/pause/data/pause_repository.dart';
import 'package:onda_pilot/features/pause/domain/breathing_engine.dart';
import 'package:onda_pilot/features/pause/domain/checkin.dart';
import 'package:onda_pilot/features/privacy/data/privacy_repository.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/privacy/domain/consent.dart';
import 'package:onda_pilot/features/sync/outbox_uploader.dart';

import '../support/harness.dart';

/// Outbox uploader (§6.7) against a mocked ApiClient, with a controllable clock.
void main() {
  setUpAll(() {
    registerApiFallbacks();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late MockApiClient api;
  late SyncLogger log;
  late OutboxUploader uploader;
  late DateTime now;
  late StreamController<Object?> connectivity;

  T at<T>(T Function() body) => withClock(Clock(() => now), body);

  setUp(() {
    now = DateTime(2026, 12, 1, 14, 30);
    db = openMemoryDatabase();
    api = MockApiClient();
    log = SyncLogger();
    connectivity = StreamController<Object?>.broadcast();
    uploader = OutboxUploader(
      db: db,
      api: api,
      log: log,
      connectivityChanges: connectivity.stream,
    );
    when(() => api.health()).thenAnswer((_) async => true);
  });

  tearDown(() async {
    await uploader.dispose();
    await connectivity.close();
    await db.close();
  });

  Future<void> addEvents(int n, {int from = 1}) async {
    for (var i = from; i < from + n; i++) {
      await db.eventsDao.insertWithOutbox(
        EventsCompanion.insert(
          eventId: 'e$i',
          deviceId: 'VW-01',
          epoch: 1,
          seq: i,
          deviceTimeMs: 1000 * i,
          correctedTimeMs: 2000 * i,
          receivedAtMs: 3000 * i,
        ),
        now.millisecondsSinceEpoch,
      );
    }
  }

  BatchResult ok(List<EventDto> dtos) =>
      BatchResult(stored: dtos.length, duplicates: 0);

  test(
    'uploads due events in one batch with ISO times, marks sent, logs result',
    () async {
      await addEvents(3);
      List<EventDto>? got;
      when(() => api.uploadEvents(any())).thenAnswer((inv) async {
        got = inv.positionalArguments.first as List<EventDto>;
        return ok(got!);
      });
      await at(() => uploader.kick());
      expect(got!.map((e) => e.eventId), ['e1', 'e2', 'e3']);
      final j = got!.first.toJson();
      expect(
        j['deviceTime'],
        DateTime.fromMillisecondsSinceEpoch(
          1000,
          isUtc: true,
        ).toIso8601String(),
      );
      expect(j['correctedTime'], endsWith('Z'));
      expect(j.keys.toSet(), {
        'eventId',
        'deviceId',
        'epoch',
        'seq',
        'deviceTime',
        'correctedTime',
        'kind',
      });
      final rows = await db.outboxDao.all();
      expect(
        rows.every((r) => r.sentAtMs == now.millisecondsSinceEpoch),
        isTrue,
      );
      expect(
        log.entries.last.text,
        'uploaded 3 events → server: 3 new · 0 duplicates ignored',
      );
      expect(uploader.currentStatus.serverOnline, isTrue);
    },
  );

  test('batches of at most 50', () async {
    await addEvents(120);
    final sizes = <int>[];
    when(() => api.uploadEvents(any())).thenAnswer((inv) async {
      final l = inv.positionalArguments.first as List<EventDto>;
      sizes.add(l.length);
      return ok(l);
    });
    await at(() => uploader.kick());
    expect(sizes, [50, 50, 20]);
  });

  test(
    'network error / 5xx → retry with backoff min(60, 2^attempts) s',
    () async {
      await addEvents(1);
      when(() => api.uploadEvents(any()))
          .thenThrow(const ApiException(message: 'connection refused'));
      final delays = <int>[];
      for (var i = 0; i < 7; i++) {
        await at(() => uploader.kick());
        final r = (await db.outboxDao.all()).single;
        delays.add((r.nextTryAtMs! - now.millisecondsSinceEpoch) ~/ 1000);
        expect(r.attempts, i + 1);
        expect(r.lastError, contains('network'));
        // Not due yet: a kick now must not call the API again.
        clearInteractions(api);
        await at(() => uploader.kick());
        verifyNever(() => api.uploadEvents(any()));
        now = DateTime.fromMillisecondsSinceEpoch(r.nextTryAtMs!);
      }
      expect(delays, [2, 4, 8, 16, 32, 60, 60]);
      expect(uploader.currentStatus.serverOnline, isFalse);
      expect(log.entries.last.text, contains('retry in 60 s'));

      when(() => api.uploadEvents(any()))
          .thenThrow(const ApiException(statusCode: 503, message: 'down'));
      await at(() => uploader.kick());
      expect((await db.outboxDao.all()).single.sentAtMs, isNull);
      expect((await db.outboxDao.all()).single.attempts, 8);

      // Server back → uploaded.
      when(() => api.uploadEvents(any())).thenAnswer(
        (inv) async => ok(inv.positionalArguments.first as List<EventDto>),
      );
      now = now.add(const Duration(seconds: 60));
      await at(() => uploader.kick());
      expect((await db.outboxDao.all()).single.sentAtMs, isNotNull);
    },
  );

  test(
    '4xx → parked with last_error, never retried, counted as parked',
    () async {
      await addEvents(2);
      when(() => api.uploadEvents(any())).thenThrow(
        const ApiException(
          statusCode: 400,
          message: 'property foo should not exist',
        ),
      );
      await at(() => uploader.kick());
      final rows = await db.outboxDao.all();
      expect(
        rows.every((r) => r.nextTryAtMs == null && r.sentAtMs == null),
        isTrue,
      );
      expect(rows.first.lastError, '400: property foo should not exist');
      expect(log.entries.last.text, contains('rejected'));
      clearInteractions(api);
      now = now.add(const Duration(hours: 1));
      await at(() => uploader.kick());
      verifyNever(() => api.uploadEvents(any()));
      final counts = await db.outboxDao.watchCounts().first;
      expect((counts.waiting, counts.parked), (0, 2));
    },
  );

  test(
    '§2 step 5: server down → "2 waiting"; back up → uploaded automatically',
    () async {
      when(() => api.health()).thenAnswer((_) async => false);
      when(() => api.uploadEvents(any()))
          .thenThrow(const ApiException(message: 'refused'));
      final fast = OutboxUploader(
        db: db,
        api: api,
        log: log,
        interval: const Duration(milliseconds: 50),
        maxBackoff: const Duration(milliseconds: 1),
      );
      final statuses = <OutboxStatus>[];
      final sub = fast.status.listen(statuses.add);
      fast.start();
      await addEvents(2);
      await until(
        () => statuses.any((s) => s.waiting == 2 && s.serverOnline == false),
      );
      when(() => api.health()).thenAnswer((_) async => true);
      when(() => api.uploadEvents(any())).thenAnswer(
        (inv) async => ok(inv.positionalArguments.first as List<EventDto>),
      );
      await until(
        () =>
            fast.currentStatus.waiting == 0 &&
            fast.currentStatus.serverOnline == true,
        timeout: const Duration(seconds: 5),
      );
      expect(
        (await db.outboxDao.all()).every((r) => r.sentAtMs != null),
        isTrue,
      );
      await sub.cancel();
      await fast.dispose();
    },
  );

  test(
    'new outbox row triggers an upload without waiting for the timer',
    () async {
      when(() => api.uploadEvents(any())).thenAnswer(
        (inv) async => ok(inv.positionalArguments.first as List<EventDto>),
      );
      final slow = OutboxUploader(
        db: db,
        api: api,
        log: log,
        interval: const Duration(hours: 1),
      );
      slow.start();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await addEvents(1);
      await until(
        () async => (await db.outboxDao.all()).single.sentAtMs != null,
      );
      await slow.dispose();
    },
  );

  test(
    'connectivity change retries immediately, ignoring the backoff',
    () async {
      await addEvents(1);
      when(() => api.uploadEvents(any()))
          .thenThrow(const ApiException(message: 'offline'));
      await uploader.kick();
      expect((await db.outboxDao.all()).single.attempts, 1);
      when(() => api.uploadEvents(any())).thenAnswer(
        (inv) async => ok(inv.positionalArguments.first as List<EventDto>),
      );
      uploader.start();
      connectivity.add(['wifi']);
      await until(
        () async => (await db.outboxDao.all()).single.sentAtMs != null,
      );
      expect(
        log.entries.map((e) => e.text),
        contains('connectivity changed, retrying uploads'),
      );
    },
  );

  test('Replay outbox: re-POSTs the last 10 sent events; server reports duplicates', () async {
    await addEvents(12);
    when(() => api.uploadEvents(any())).thenAnswer(
      (inv) async => ok(inv.positionalArguments.first as List<EventDto>),
    );
    await at(() => uploader.kick());
    List<EventDto>? replayed;
    when(() => api.uploadEvents(any())).thenAnswer((inv) async {
      replayed = inv.positionalArguments.first as List<EventDto>;
      return BatchResult(stored: 0, duplicates: replayed!.length);
    });
    final r = await uploader.replayOutbox();
    expect(replayed, hasLength(10));
    expect((r.sent, r.stored, r.duplicates), (10, 0, 10));
    expect(log.entries.last.text, 'server: 0 new · 10 duplicates ignored');
    // Nothing changes locally.
    expect((await db.outboxDao.all()).every((o) => o.sentAtMs != null), isTrue);
    expect(await db.outboxDao.all(), hasLength(12));
  });

  test(
    'sessions, check-ins and consents are posted with the backend shapes',
    () async {
      when(() => api.postSession(any())).thenAnswer(
        (_) async => const IdempotentResult(ok: true, duplicate: false),
      );
      when(() => api.postCheckin(any())).thenAnswer(
        (_) async => const IdempotentResult(ok: true, duplicate: true),
      );
      when(() => api.postConsent(any())).thenAnswer((_) async {});
      final pause = PauseRepository(db);
      final session = await at(
        () => pause.saveSession(
          BreathingResult(
            startedAt: now,
            endedAt: now.add(const Duration(minutes: 2)),
            completedBreaths: 12,
            endedEarly: false,
            pattern: BreathPattern.demo,
            breathingTime: const Duration(minutes: 2),
          ),
        ),
      );
      await at(
        () => pause.saveCheckin(
          CheckinAnswer.better,
          sessionId: session.sessionId,
        ),
      );
      final privacy = PrivacyRepository(
        db: db,
        api: api,
        secure: SecureStore(InMemorySecureKeyValue()),
      );
      await at(() => privacy.setConsent(ConsentPurpose.app, true));

      await at(() => uploader.kick());
      final s =
          verify(() => api.postSession(captureAny())).captured.single
              as SessionDto;
      expect(s.toJson(), {
        'sessionId': session.sessionId,
        'momentEventId': null,
        'startedAt': now.toUtc().toIso8601String(),
        'endedAt': now
            .add(const Duration(minutes: 2))
            .toUtc()
            .toIso8601String(),
        'plannedBreaths': 12,
        'completedBreaths': 12,
        'endedEarly': false,
        'pattern': {'inSec': 4, 'outSec': 6},
      });
      final c =
          verify(() => api.postCheckin(captureAny())).captured.single
              as CheckinDto;
      expect(c.toJson().keys.toSet(), {
        'checkinId',
        'sessionId',
        'answer',
        'at',
      });
      expect(c.answer, 'better');
      final k =
          verify(() => api.postConsent(captureAny())).captured.single
              as ConsentDto;
      expect(k.toJson(), {
        'purpose': 'app',
        'version': '2026-12-01',
        'granted': true,
      });
      expect(
        (await db.outboxDao.all()).every((o) => o.sentAtMs != null),
        isTrue,
      );
      expect(
        log.entries.map((e) => e.text),
        contains('uploaded check-in "better" (duplicate ignored)'),
      );
    },
  );

  test('missing local row is parked, not retried forever', () async {
    await db.outboxDao.enqueue('event', 'ghost', now.millisecondsSinceEpoch);
    await at(() => uploader.kick());
    final r = (await db.outboxDao.all()).single;
    expect((r.nextTryAtMs, r.lastError), (null, 'local row missing'));
  });

  test('no upload without an access token', () async {
    await addEvents(1);
    final gated = OutboxUploader(
      db: db,
      api: api,
      log: log,
      canUpload: () async => false,
    );
    await gated.kick();
    verifyNever(() => api.uploadEvents(any()));
    await gated.dispose();
  });

  test('health check drives Server Online/Offline', () async {
    when(() => api.health()).thenAnswer((_) async => false);
    expect(await uploader.checkHealth(), isFalse);
    expect(uploader.currentStatus.serverOnline, isFalse);
    expect(log.entries.last.text, 'server offline');
  });

  test('backoffFor', () {
    expect([0, 1, 2, 5, 6, 10].map((a) => uploader.backoffFor(a).inSeconds), [
      1,
      2,
      4,
      32,
      60,
      60,
    ]);
  });
}
