import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/data/api/api_client.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/onboarding/data/onboarding_repository.dart';
import 'package:onda_pilot/features/onboarding/domain/invite.dart';
import 'package:onda_pilot/features/pause/data/pause_repository.dart';
import 'package:onda_pilot/features/pause/domain/breathing_engine.dart';
import 'package:onda_pilot/features/pause/domain/checkin.dart';
import 'package:onda_pilot/features/privacy/data/privacy_repository.dart';
import 'package:onda_pilot/features/privacy/domain/consent.dart';

import '../support/harness.dart';

void main() {
  setUpAll(() {
    registerApiFallbacks();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late MockApiClient api;
  late InMemorySecureKeyValue kv;
  late SecureStore secure;
  setUp(() {
    db = openMemoryDatabase();
    api = MockApiClient();
    kv = InMemorySecureKeyValue();
    secure = SecureStore(kv);
  });
  tearDown(() => db.close());

  group('PauseRepository (§6.9, §6.10)', () {
    final start = DateTime(2026, 12, 1, 14, 30);
    BreathingResult result({bool early = false, int breaths = 12}) =>
        BreathingResult(
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 2)),
          completedBreaths: breaths,
          endedEarly: early,
          pattern: BreathPattern.demo,
          breathingTime: const Duration(minutes: 2),
        );

    test(
      'saves session + outbox job in one go and marks the moment opened',
      () async {
        await db.eventsDao.insertWithOutbox(
          EventsCompanion.insert(
            eventId: 'm1',
            deviceId: 'VW-01',
            epoch: 1,
            seq: 1,
            deviceTimeMs: 0,
            correctedTimeMs: 0,
            receivedAtMs: 0,
          ),
          0,
        );
        final repo = PauseRepository(db);
        final s = await repo.saveSession(
          result(early: true, breaths: 5),
          momentEventId: 'm1',
        );
        final row = (await db.pauseDao.sessionById(s.sessionId))!;
        expect(
          (row.plannedBreaths, row.completedBreaths, row.endedEarly),
          (12, 5, true),
        );
        expect((row.patternInSec, row.patternOutSec), (4, 6));
        expect(row.momentEventId, 'm1');
        expect((await db.eventsDao.byId('m1'))!.handled, 'opened');
        final kinds = (await db.outboxDao.all())
            .map((o) => (o.kind, o.ref))
            .toList();
        expect(kinds, contains(('session', s.sessionId)));
        expect(
          (await repo.getSession(s.sessionId))!.duration,
          const Duration(minutes: 2),
        );
      },
    );

    test('check-ins: better | same | worse | skipped → DB + outbox; worse shows support', () async {
      final repo = PauseRepository(db);
      for (final a in CheckinAnswer.values) {
        await repo.saveCheckin(a, sessionId: 's1');
      }
      final rows = await db.select(db.checkins).get();
      expect(rows.map((r) => r.answer).toSet(), {
        'better',
        'same',
        'worse',
        'skipped',
      });
      expect(
        (await db.outboxDao.all()).where((o) => o.kind == 'checkin'),
        hasLength(4),
      );
      expect(CheckinAnswer.worse.showsSupport, isTrue);
      expect(CheckinAnswer.same.showsSupport, isFalse);
    });
  });

  group('PrivacyRepository (§10.3, §10.17)', () {
    PrivacyRepository repo({List<String>? calls, Directory? dir}) =>
        PrivacyRepository(
          db: db,
          api: api,
          secure: secure,
          log: SyncLogger(),
          exportDirectory: () async =>
              dir ?? Directory.systemTemp.createTempSync('onda'),
          onWiped: () async => calls?.add('forget device'),
        );

    test(
      'consents are append-only history + outbox; latest decision wins',
      () async {
        final r = repo();
        final latest = <bool>[];
        final sub = r.watchConsent(ConsentPurpose.research).listen(latest.add);
        await r.setConsent(ConsentPurpose.app, true);
        await r.setConsent(ConsentPurpose.research, true);
        await r.setConsent(ConsentPurpose.research, false);
        final history = await r.watchConsentHistory().first;
        expect(history.map((c) => (c.purpose, c.granted)), [
          (ConsentPurpose.research, false),
          (ConsentPurpose.research, true),
          (ConsentPurpose.app, true),
        ]);
        expect(history.every((c) => c.version == '2026-12-01'), isTrue);
        expect(
          (await db.outboxDao.all()).where((o) => o.kind == 'consent'),
          hasLength(3),
        );
        await until(
          () =>
              latest.isNotEmpty &&
              latest.last == false &&
              latest.contains(true),
        );
        await sub.cancel();
      },
    );

    test(
      'export → onda-export-YYYY-MM-DD.json with the server payload',
      () async {
        final payload = {
          'participant': {
            'participantId': 'uuid-1',
            'pseudoId': 'P-7F3A9C',
            'createdAt': '2026-12-01T00:00:00Z',
          },
          'consents': [],
          'devices': [],
          'events': [],
          'sessions': [],
          'checkins': [],
        };
        when(() => api.exportMe()).thenAnswer((_) async => payload);
        final dir = Directory.systemTemp.createTempSync('onda-export');
        final file = await withClock(
          Clock.fixed(DateTime(2026, 12, 1, 9)),
          () => repo(dir: dir).exportToFile(),
        );
        expect(file.uri.pathSegments.last, 'onda-export-2026-12-01.json');
        expect(jsonDecode(await file.readAsString()), payload);
        dir.deleteSync(recursive: true);
      },
    );

    test('delete account: DELETE /me first, then wipe DB + secure storage (DB key kept)', () async {
      await seedAccount(secure);
      await secure.saveBond(
        const Bond(deviceId: 'VW-01', bondKey: 'k', participantId: 'P-7F3A9C'),
      );
      final key = await secure.databaseKey();
      await repo().setConsent(ConsentPurpose.app, true);
      await db.syncLogDao.add(1, 'info', 'x');
      final calls = <String>[];
      when(() => api.deleteMe())
          .thenAnswer((_) async => calls.add('DELETE /me'));
      await repo(calls: calls).deleteAccount();
      expect(calls, ['DELETE /me', 'forget device']);
      expect(await db.select(db.consents).get(), isEmpty);
      expect(await db.outboxDao.all(), isEmpty);
      expect(await db.syncLogDao.recent(10), isEmpty);
      expect(await secure.accessToken, isNull);
      expect(await secure.bond, isNull);
      expect(await secure.pseudoId, isNull);
      expect((await secure.databaseKey()).keyHex, key.keyHex);
    });

    test(
      'delete account: server failure leaves everything local untouched',
      () async {
        await seedAccount(secure);
        await repo().setConsent(ConsentPurpose.app, true);
        when(() => api.deleteMe())
            .thenThrow(const ApiException(message: 'offline'));
        await expectLater(repo().deleteAccount(), throwsA(isA<ApiException>()));
        expect(await secure.accessToken, 'token');
        expect(await db.select(db.consents).get(), hasLength(1));
      },
    );
  });

  group('Onboarding (§10.2, §6.11)', () {
    test('redeem stores token + ids; code is normalised', () async {
      when(() => api.redeemInvite(any())).thenAnswer(
        (_) async => const RedeemResponse(
          participantId: 'uuid-1',
          pseudoId: 'P-7F3A9C',
          accessToken: 'jwt',
        ),
      );
      final repo = OnboardingRepository(api: api, secure: secure);
      final account = await repo.redeem('abcd1234');
      verify(() => api.redeemInvite('ABCD-1234')).called(1);
      expect(account.pseudoId, 'P-7F3A9C');
      expect(await secure.accessToken, 'jwt');
      expect(await secure.participantId, 'uuid-1');
    });

    test(
      'typed failures: 404 notFound, 410 expired/used/revoked, network',
      () async {
        final repo = OnboardingRepository(api: api, secure: secure);
        Future<InviteFailure> failureFor(ApiException e) async {
          when(() => api.redeemInvite(any())).thenThrow(e);
          try {
            await repo.redeem('ABCD-1234');
          } on InviteException catch (x) {
            return x.failure;
          }
          fail('no exception');
        }

        expect(
          await failureFor(
            const ApiException(
              statusCode: 404,
              reason: 'unknown',
              message: 'x',
            ),
          ),
          InviteFailure.notFound,
        );
        expect(
          await failureFor(
            const ApiException(
              statusCode: 410,
              reason: 'expired',
              message: 'x',
            ),
          ),
          InviteFailure.expired,
        );
        expect(
          await failureFor(
            const ApiException(statusCode: 410, reason: 'used', message: 'x'),
          ),
          InviteFailure.used,
        );
        expect(
          await failureFor(
            const ApiException(
              statusCode: 410,
              reason: 'revoked',
              message: 'x',
            ),
          ),
          InviteFailure.revoked,
        );
        expect(
          await failureFor(const ApiException(message: 'refused')),
          InviteFailure.network,
        );
        expect(await secure.accessToken, isNull);
        expect(
          InviteFailure.expired.message,
          'That code has expired. Ask for a new invite.',
        );
        expect(InviteFailure.used.message, 'That code has already been used.');
        expect(InviteFailure.notFound.message, "We couldn't find that code.");
      },
    );

    test('start route: /welcome → /pair → /home', () async {
      final repo = OnboardingRepository(api: api, secure: secure);
      expect(await repo.startRoute(), '/welcome');
      await seedAccount(secure);
      expect(await repo.startRoute(), '/pair');
      await secure.saveBond(
        const Bond(deviceId: 'VW-01', bondKey: 'k', participantId: 'P'),
      );
      expect(await repo.startRoute(), '/home');
    });

    test('invite code formatting', () {
      expect(formatInviteCode('abcd'), 'ABCD');
      expect(formatInviteCode('abcd1'), 'ABCD-1');
      expect(formatInviteCode('ab-cd 12 34 99'), 'ABCD-1234');
      expect(isCompleteInviteCode('ABCD-123'), isFalse);
      expect(isCompleteInviteCode('ABCD-1234'), isTrue);
    });
  });

  group('SecureStore', () {
    test('database key: 32 random bytes as hex, created once', () async {
      final a = await secure.databaseKey();
      expect(a.created, isTrue);
      expect(a.keyHex, matches(RegExp(r'^[0-9a-f]{64}$')));
      final b = await secure.databaseKey();
      expect((b.created, b.keyHex), (false, a.keyHex));
    });

    test('saving a new bond clears the registration flag', () async {
      await secure.setDeviceRegistered();
      await secure.saveBond(
        const Bond(deviceId: 'VW-01', bondKey: 'k', participantId: 'P'),
      );
      expect(await secure.deviceRegistered, isFalse);
    });
  });
}
