import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/core/widgets/widgets.dart';
import 'package:onda_pilot/features/device/presentation/device_screen.dart';
import 'package:onda_pilot/features/device/presentation/pair_screen.dart';
import 'package:onda_pilot/features/device/presentation/sync_details_screen.dart';
import 'package:onda_pilot/features/device/presentation/sync_log_screen.dart';
import 'package:onda_pilot/features/device/presentation/view_models.dart';
import 'package:onda_pilot/features/moments/presentation/home_screen.dart';
import 'package:onda_pilot/features/moments/presentation/view_models.dart';
import 'package:onda_pilot/features/onboarding/presentation/invite_screen.dart';
import 'package:onda_pilot/features/pause/presentation/breathing_screen.dart';
import 'package:onda_pilot/features/pause/presentation/check_in_screen.dart';
import 'package:onda_pilot/features/pause/presentation/view_models.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  group('state variants render at 130 % without overflow', () {
    final now = DateTime(2026, 12, 1, 15);
    final variants = <String, Widget>{
      for (final s in PairStatus.values)
        'pair ${s.name}': PairScreen(
          status: s,
          onBack: () {},
          onSkipToDemo: () {},
          onConnect: () {},
        ),
      for (final k in DevicePillKind.values)
        'home pill ${k.name}': HomeScreen(
          vm: HomeViewModel(
            pill: DevicePill(k, battery: 12),
            date: now,
            momentsNoticed: 12,
            pausesTaken: 10,
            banner: const MomentBannerVm(eventId: 'e1', minutesAgo: 4),
            items: [
              for (var i = 0; i < 7; i++)
                TodayItem(
                  at: now,
                  kind: TodayItemKind.values[i % 3],
                  checkIn: TodayCheckIn.values[i % 3],
                ),
            ],
          ),
          onOpenDevice: () {},
          onOpenMoment: (_) {},
          onTakeMoment: () {},
        ),
      'home empty': HomeScreen(
        vm: HomeViewModel(
          pill: const DevicePill(DevicePillKind.notNearby),
          date: now,
          momentsNoticed: 0,
          pausesTaken: 0,
        ),
        onOpenDevice: () {},
        onOpenMoment: (_) {},
        onTakeMoment: () {},
      ),
      'device away + warnings': DeviceScreen(
        vm: const DeviceViewModel(
          connected: false,
          battery: 12,
          savedOnDevice: 20,
          lastSyncedLabel: '3 h ago',
          storageFull: true,
          batteryLow: true,
        ),
        onSyncNow: () {},
        onReconnect: () {},
        onSyncDetails: () {},
      ),
      'sync idle': SyncDetailsScreen(
        vm: const SyncDetailsViewModel(
          syncing: false,
          lastSyncedLabel: '09:21',
        ),
        onBack: () {},
        onAutoSyncChanged: (_) {},
        onMobileDataChanged: (_) {},
        onOpenLog: () {},
      ),
      'sync log 250 lines offline': SyncLogScreen(
        vm: SyncLogViewModel(
          wearableConnected: false,
          lastSavedSeq: null,
          outboxWaiting: 2,
          serverOnline: false,
          lines: [
            for (var i = 0; i < 250; i++)
              SyncLogLine(
                atMs: i * 1000,
                dir: SyncLogDir.values[i % 4],
                text: '→ REQ_SINCE seq $i',
              ),
          ],
        ),
        onBack: () {},
        onReplayOutbox: () {},
      ),
      'breathing exhale paused': BreathingScreen(
        vm: const BreathingViewModel(
          phase: BreathPhase.exhale,
          countdown: 6,
          breathIndex: 12,
          remaining: Duration(seconds: 6),
          paused: true,
        ),
        onPauseResume: () {},
        onEndSession: () {},
      ),
      'check-in ended early': CheckInScreen(
        endedEarly: true,
        minutes: 1,
        onAnswer: (_) {},
      ),
    };
    for (final e in variants.entries) {
      testWidgets(e.key, (tester) async {
        setPhone(tester, textScale: 1.3);
        await pumpScreen(tester, e.value);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('invite: formats the dash and enables Continue at 8 chars', (
    tester,
  ) async {
    setPhone(tester);
    String? submitted;
    await pumpScreen(
      tester,
      InviteScreen(onBack: () {}, onSubmit: (c) => submitted = c),
    );
    await tester.enterText(find.byType(TextField), 'abcd12');
    await tester.pump();
    expect(find.text('ABCD-12'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    expect(submitted, isNull);
    await tester.enterText(find.byType(TextField), 'abcd1234');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    expect(submitted, 'ABCD-1234');
  });

  testWidgets('breathing: reduced motion keeps the circle at full size', (
    tester,
  ) async {
    setPhone(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpScreen(
      tester,
      BreathingScreen(
        vm: const BreathingViewModel(
          phase: BreathPhase.inhale,
          countdown: 4,
          breathIndex: 1,
          remaining: Duration(minutes: 2),
        ),
        onPauseResume: () {},
        onEndSession: () {},
      ),
    );
    // v3 look: the breathing circle is a GlowRing, 282 at full size.
    final circle = tester.getSize(find.byType(GlowRing));
    expect(circle.width, closeTo(282, 0.5));
  });
}
