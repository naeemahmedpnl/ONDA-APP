import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/core/config.dart';
import 'package:onda_pilot/core/di/services.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/pause/domain/breathing_engine.dart';
import 'package:onda_pilot/features/pause/domain/checkin.dart';
import 'package:onda_pilot/features/privacy/domain/consent.dart';

import '../support/fake_notifier.dart';
import '../support/harness.dart';

/// Opt-in check against the real stack (Node virtual wearable + NestJS
/// backend). Skipped unless ONDA_LIVE=1:
///
/// ```
/// ONDA_LIVE=1 WEARABLE_WS=ws://localhost:8787/link API_BASE=http://localhost:3000/v1 \
///   flutter test test/integration
/// ```
void main() {
  final env = Platform.environment;
  final live = env['ONDA_LIVE'] == '1';
  final wsUrl = env['WEARABLE_WS'] ?? Config.defaultWearableWs;
  final apiBase = env['API_BASE'] ?? Config.defaultApiBase;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test(
    'phone ⇄ Node wearable ⇄ backend: pair, live, out of range, clock, outbox, replay, delete',
    () async {
      final control = await WebSocket.connect(
        wsUrl.replaceFirst('/link', '/control'),
      );
      control.listen((_) {});
      void cmd(String c, [Object? value]) => control.add(
        jsonEncode({
          'cmd': c,
          'args': {'value': ?value},
        }),
      );
      // Fresh wearable: empty buffer, no bond, new epoch.
      cmd('reset');
      cmd('setInRange', true);
      cmd('setClockOffset', 0);
      await wait(const Duration(milliseconds: 200));

      final code =
          (await Dio().post<Map<String, dynamic>>('$apiBase/dev/invite'))
                  .data!['code']
              as String;
      final services = await AppServices.create(
        Config(apiBase: apiBase, wearableWs: wsUrl),
        database: openMemoryDatabase(),
        secureStorage: InMemorySecureKeyValue(),
        notifier: FakeNotifier(),
        connectivityChanges: const Stream.empty(),
        exportDirectory: () async =>
            Directory.systemTemp.createTemp('onda-export'),
        bindLifecycle: false,
      );
      final device = services.device;
      final lines = <String>[];
      services.log.onEntry.listen(
        (e) => lines.add('${e.dir.name.padRight(8)} ${e.text}'),
      );
      try {
        await services.onboarding.redeem(code);
        await services.privacy.setConsent(ConsentPurpose.app, true);
        expect(await device.scanAndPair(), isTrue);
        await until(
          () => device.state.status == ConnectionStatus.connected,
          timeout: const Duration(seconds: 10),
        );
        expect(device.state.deviceId, 'VW-01');

        // Live moment.
        final moments = <String>[];
        services.alerts.foregroundMoments.listen((m) => moments.add(m.eventId));
        cmd('simulate');
        await until(
          () => moments.length == 1,
          timeout: const Duration(seconds: 5),
        );

        // Out of range, 3 events, back in range → catch up within 5 s.
        cmd('setInRange', false);
        await until(() => device.state.isOutOfRange);
        for (var i = 0; i < 3; i++) {
          cmd('simulate');
        }
        await wait(const Duration(seconds: 4));
        final back = DateTime.now();
        cmd('setInRange', true);
        await until(
          () => device.state.isConnected,
          timeout: const Duration(seconds: 6),
        );
        expect(
          DateTime.now().difference(back),
          lessThan(const Duration(seconds: 5)),
        );
        await until(() async => await services.db.eventsDao.count() == 4);
        await until(
          () => device.state.bufferCount == 0,
          timeout: const Duration(seconds: 5),
        );

        // Drop link mid-sync with 5 buffered → nothing lost or repeated.
        cmd('setInRange', false);
        await until(() => device.state.isOutOfRange);
        for (var i = 0; i < 5; i++) {
          cmd('simulate');
        }
        cmd('dropLinkMidSync');
        cmd('setInRange', true);
        await until(
          () async => await services.db.eventsDao.count() == 9,
          timeout: const Duration(seconds: 15),
        );
        await until(
          () => device.state.isConnected && device.state.bufferCount == 0,
          timeout: const Duration(seconds: 10),
        );

        // Clock 2 h behind → corrected times right.
        cmd('setClockOffset', -7200000);
        cmd('setInRange', false);
        await until(() => device.state.isOutOfRange);
        cmd('setInRange', true);
        await until(
          () => device.state.isConnected,
          timeout: const Duration(seconds: 6),
        );
        expect(lines.any((l) => l.contains('clock offset −2:00:0')), isTrue);
        final before = DateTime.now().millisecondsSinceEpoch;
        cmd('simulate');
        await until(() async => await services.db.eventsDao.count() == 10);
        final newest = (await services.db.eventsDao.all()).reduce(
          (a, b) => a.receivedAtMs > b.receivedAtMs ? a : b,
        );
        expect((newest.correctedTimeMs - before).abs(), lessThan(3000));
        cmd('setClockOffset', 0);

        // Pause + check-in, then the outbox drains to the backend with no 4xx.
        final s = await services.pause.saveSession(
          BreathingResult(
            startedAt: DateTime.now().subtract(const Duration(minutes: 2)),
            endedAt: DateTime.now(),
            completedBreaths: 12,
            endedEarly: false,
            pattern: BreathPattern.demo,
            breathingTime: const Duration(minutes: 2),
          ),
          momentEventId: moments.first,
        );
        await services.pause.saveCheckin(
          CheckinAnswer.better,
          sessionId: s.sessionId,
        );
        await until(
          () => services.uploader.currentStatus.waiting == 0,
          timeout: const Duration(seconds: 20),
        );
        expect(
          services.uploader.currentStatus.parked,
          0,
          reason: services.uploader.currentStatus.lastError ?? '',
        );

        final replay = await services.replayOutbox();
        expect((replay.stored, replay.duplicates), (0, 10));
        expect(lines.last, contains('server: 0 new · 10 duplicates ignored'));

        final export = await services.privacy.exportToFile();
        final data =
            jsonDecode(await export.readAsString()) as Map<String, dynamic>;
        expect((data['events'] as List).length, 10);
        expect((data['sessions'] as List).length, 1);

        await services.deleteAccount();
        expect(await services.startRoute(), '/welcome');
      } finally {
        // ignore: avoid_print
        print(lines.join('\n'));
        await control.close();
        await services.dispose();
      }
    },
    skip: live
        ? false
        : 'set ONDA_LIVE=1 with the wearable and backend running',
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
