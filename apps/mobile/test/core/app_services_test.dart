import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onda_pilot/core/config.dart';
import 'package:onda_pilot/core/di/services.dart';
import 'package:onda_pilot/data/api/api_client.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';
import 'package:onda_pilot/features/moments/domain/moment.dart';
import 'package:onda_pilot/features/pause/domain/breathing_engine.dart';
import 'package:onda_pilot/features/pause/domain/checkin.dart';
import 'package:onda_pilot/features/privacy/domain/consent.dart';

import '../support/fake_notifier.dart';
import '../support/harness.dart';

/// The composition root wires a working app: invite → pair → moment → pause →
/// check-in → upload → delete, all through the public AppServices API.
void main() {
  setUpAll(() {
    registerApiFallbacks();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('end-to-end through AppServices', () async {
    final api = MockApiClient();
    when(() => api.health()).thenAnswer((_) async => true);
    when(() => api.redeemInvite(any())).thenAnswer(
      (_) async => const RedeemResponse(
        participantId: 'uuid-1',
        pseudoId: 'P-7F3A9C',
        accessToken: 'jwt',
      ),
    );
    when(() => api.registerDevice(any())).thenAnswer((_) async {});
    when(() => api.postConsent(any())).thenAnswer((_) async {});
    when(() => api.uploadEvents(any())).thenAnswer(
      (inv) async => BatchResult(
        stored: (inv.positionalArguments.first as List).length,
        duplicates: 0,
      ),
    );
    when(() => api.postSession(any())).thenAnswer(
      (_) async => const IdempotentResult(ok: true, duplicate: false),
    );
    when(() => api.postCheckin(any())).thenAnswer(
      (_) async => const IdempotentResult(ok: true, duplicate: false),
    );
    when(() => api.deleteMe()).thenAnswer((_) async {});

    final sim = VirtualWearableSim();
    final notifier = FakeNotifier();
    final services = await AppServices.create(
      const Config(),
      database: openMemoryDatabase(),
      secureStorage: InMemorySecureKeyValue(),
      api: api,
      transport: SimTransport(sim),
      notifier: notifier,
      connectivityChanges: const Stream.empty(),
      timings: fastTimings,
      bindLifecycle: false,
    );

    expect(await services.startRoute(), '/welcome');
    await services.onboarding.redeem('abcd-1234');
    expect(await services.startRoute(), '/pair');
    await services.privacy.setConsent(ConsentPurpose.app, true);

    expect(await services.device.scanAndPair(), isTrue);
    await until(
      () => services.device.state.status == ConnectionStatus.connected,
    );
    expect(await services.startRoute(), '/home');
    expect(sim.bond?.participantId, 'P-7F3A9C');

    // A live moment reaches the in-app banner stream (app in foreground)…
    final inApp = <MomentNoticed>[];
    final sub = services.alerts.foregroundMoments.listen(inApp.add);
    final e = sim.simulateChange()!;
    await until(() => inApp.isNotEmpty);
    expect(inApp.single.eventId, e.eventId);
    final home = await services.moments.watchHome().first;
    expect(home.currentMoment?.eventId, e.eventId);

    // …and in background as a notification.
    services.setForeground(false);
    sim.simulateChange();
    await until(() => notifier.shown.isNotEmpty);
    services.setForeground(true);

    // Pause + check-in, then everything uploads.
    final session = await services.pause.saveSession(
      BreathingResult(
        startedAt: DateTime.now(),
        endedAt: DateTime.now().add(const Duration(minutes: 2)),
        completedBreaths: 12,
        endedEarly: false,
        pattern: BreathPattern.demo,
        breathingTime: const Duration(minutes: 2),
      ),
      momentEventId: e.eventId,
    );
    await services.pause.saveCheckin(
      CheckinAnswer.better,
      sessionId: session.sessionId,
    );
    await until(
      () =>
          services.uploader.currentStatus.waiting == 0 &&
          services.uploader.currentStatus.serverOnline == true,
      timeout: const Duration(seconds: 10),
    );
    verify(() => api.postSession(any())).called(1);
    verify(() => api.postCheckin(any())).called(1);
    verify(() => api.postConsent(any())).called(1);

    // Replay outbox goes through the uploader.
    when(() => api.uploadEvents(any())).thenAnswer(
      (inv) async => BatchResult(
        stored: 0,
        duplicates: (inv.positionalArguments.first as List).length,
      ),
    );
    final replay = await services.replayOutbox();
    expect((replay.stored, replay.duplicates), (0, 2));
    expect(
      services.log.entries.last.text,
      'server: 0 new · 2 duplicates ignored',
    );

    // Delete account → wiped, notPaired, back to /welcome.
    await services.deleteAccount();
    expect(services.device.state.status, ConnectionStatus.notPaired);
    expect(await services.startRoute(), '/welcome');
    expect(await services.db.eventsDao.count(), 0);

    await sub.cancel();
    await services.dispose();
  }, timeout: const Timeout(Duration(seconds: 30)));
}
