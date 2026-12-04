import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/app/app.dart';
import 'package:onda_pilot/app/app_scope.dart';
import 'package:onda_pilot/core/config.dart';
import 'package:onda_pilot/core/di/services.dart';
import 'package:onda_pilot/core/theme/theme.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';

import 'fakes.dart';

/// Emulates an iPhone 16e: 390×844 pt @3x with its safe-area insets.
void setPhone(WidgetTester tester, {double textScale = 1.0}) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

const testTimings = DeviceTimings(
  reconnectBase: Duration(milliseconds: 30),
  reconnectMax: Duration(milliseconds: 150),
  fastRetryWindow: Duration(milliseconds: 600),
  pingInterval: Duration(milliseconds: 100),
  linkLostAfter: Duration(milliseconds: 300),
  handshakeTimeout: Duration(seconds: 2),
  scanTimeout: Duration(seconds: 2),
  registerTimeout: Duration(seconds: 1),
);

/// A real [AppServices] over an in-memory DB, in-memory secure storage, a
/// fake backend and an in-process simulated wearable (no network).
Future<AppServices> buildTestServices({bool signedIn = true}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final services = await AppServices.create(
    const Config(),
    database: openMemoryDatabase(),
    secureStorage: InMemorySecureKeyValue(),
    api: FakeApi(),
    transport: SimTransport(VirtualWearableSim()),
    notifier: FakeNotifier(),
    connectivityChanges: const Stream.empty(),
    timings: testTimings,
    bindLifecycle: false,
    autoStart: false,
  );
  if (signedIn) {
    await services.secure.saveAccount(
      accessToken: 'jwt',
      participantId: 'uuid-1',
      pseudoId: 'P-TEST01',
    );
  }
  return services;
}

/// Pumps the wired app at [route] and lets a few frames run (no
/// pumpAndSettle: spinners and the breathing circle animate forever).
/// Returns the services; call [tearDownApp] at the end of the test.
Future<AppServices> pumpRoute(
  WidgetTester tester,
  String route, {
  bool signedIn = true,
}) async {
  late AppServices services;
  late AuthGate gate;
  await tester.runAsync(() async {
    services = await buildTestServices(signedIn: signedIn);
    gate = AuthGate(services);
    await gate.refresh();
  });
  await tester.pumpWidget(
    OndaApp(services: services, gate: gate, initialLocation: route),
  );
  await settle(tester);
  return services;
}

/// A few frames plus real-async time for DB streams to deliver.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Unmounts the app (cancelling streams/timers) and disposes the services.
/// Disposal may wait on timers in the fake zone (link close) and on real
/// async (DB close), so both clocks are advanced until it finishes.
Future<void> tearDownApp(WidgetTester tester, AppServices services) async {
  await tester.pumpWidget(const SizedBox());
  var done = false;
  unawaited(services.dispose().whenComplete(() => done = true));
  for (var i = 0; i < 100 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
  await tester.pump(const Duration(seconds: 2));
}

/// Pumps a single screen widget inside the app theme.
Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildOndaTheme(),
      debugShowCheckedModeBanner: false,
      home: screen,
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 500));
}

/// Loads the bundled fonts so text in tests has real metrics (the default
/// test font renders every glyph as a 1 em square).
Future<void> loadAppFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final f in [
    '400Regular',
    '500Medium',
    '600SemiBold',
    '700Bold',
    '800ExtraBold',
  ]) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans_$f.ttf'));
  }
  final mono = FontLoader('JetBrainsMono');
  for (final f in ['400Regular', '500Medium']) {
    mono.addFont(rootBundle.load('assets/fonts/JetBrainsMono_$f.ttf'));
  }
  await Future.wait([jakarta.load(), mono.load()]);
}
