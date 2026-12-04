import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';

import 'helpers.dart';

/// Behaviour of the wired app: real AppServices over in-memory fakes and the
/// in-process simulated wearable.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('signed out: tabs redirect to Welcome', (tester) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/home', signedIn: false);
    expect(find.text('Take a moment.'), findsOneWidget);
    await tearDownApp(tester, services);
  });

  testWidgets('invite: unknown code shows the error copy', (tester) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/invite', signedIn: false);
    await tester.enterText(find.byType(TextField), 'aaaa0000');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text("We couldn't find that code."), findsOneWidget);
    await tearDownApp(tester, services);
  });

  testWidgets('invite: valid code stores the token → Privacy first', (
    tester,
  ) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/invite', signedIn: false);
    await tester.enterText(find.byType(TextField), 'abcd1234');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Your signals.\nYour choice.'), findsOneWidget);
    expect(await tester.runAsync(() => services.secure.accessToken), 'jwt');
    await tearDownApp(tester, services);
  });

  testWidgets('privacy first: consent recorded, then Meet your ONDA+', (
    tester,
  ) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/privacy-intro');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(
      find.text('Your signals.\nYour choice.'),
      findsOneWidget,
      reason: 'disabled until ticked',
    );
    await tester.tap(find.textContaining('I agree to my data'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Meet your ONDA+.'), findsOneWidget);
    final history = await tester.runAsync(
      () => services.privacy.watchConsentHistory().first,
    );
    expect(history!.single.granted, isTrue);
    await tearDownApp(tester, services);
  });

  testWidgets(
    'skip to demo pairs the simulated wearable → Ready → demo moment → 38',
    (tester) async {
      setPhone(tester);
      final services = await pumpRoute(tester, '/pair');
      await tester.tap(find.text('Skip to demo'));
      for (
        var i = 0;
        i < 10 && find.text('You’re ready.').evaluate().isEmpty;
        i++
      ) {
        await settle(tester);
      }
      expect(find.text('You’re ready.'), findsOneWidget);
      expect(services.device.state.status, ConnectionStatus.connected);
      await tester.tap(find.text('Try a demo moment'));
      for (
        var i = 0;
        i < 10 && find.text('Something has changed.').evaluate().isEmpty;
        i++
      ) {
        await settle(tester);
      }
      expect(find.text('Something has changed.'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await settle(tester);
      expect(find.text('Your day'), findsOneWidget);
      expect(
        find.text('Not now'),
        findsOneWidget,
        reason: 'Today row for the skipped moment',
      );
      expect(find.text('Skipped'), findsOneWidget);
      await tearDownApp(tester, services);
    },
  );

  testWidgets(
    'breathing: Pause/Resume, End session saves → check-in → Home row',
    (tester) async {
      setPhone(tester);
      final services = await pumpRoute(tester, '/pause/session');
      expect(find.text('Breathe in'), findsOneWidget);
      expect(find.text('2:00 left'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Resume'), findsOneWidget);
      await tester.tap(find.text('End session'));
      await settle(tester);
      expect(find.text('How are you now?'), findsOneWidget);
      expect(find.text('Pause ended early'), findsOneWidget);
      await tester.tap(find.text('Same'));
      await settle(tester);
      expect(find.text('Your day'), findsOneWidget);
      await tearDownApp(tester, services);
    },
  );

  testWidgets('check-in: Worse → support sheet', (tester) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/pause/check-in');
    await tester.tap(find.text('Worse'));
    await settle(tester);
    expect(find.text('You don’t have to manage this alone.'), findsOneWidget);
    expect(find.text('Try another pause'), findsOneWidget);
    await tearDownApp(tester, services);
  });

  testWidgets(
    'tab bar switches tabs; Device shows Works on its own when not linked',
    (tester) async {
      setPhone(tester);
      final services = await pumpRoute(tester, '/home');
      expect(find.text('Your day'), findsOneWidget);
      expect(find.text('Not nearby'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Device tab'));
      await settle(tester);
      expect(find.text('Works on its own.'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Privacy tab'));
      await settle(tester);
      expect(find.text('Privacy and data'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Pause tab'));
      await settle(tester);
      expect(find.text('Slow your breathing.'), findsOneWidget);
      await tearDownApp(tester, services);
    },
  );

  testWidgets('sync log shows log lines and a labelled Back button', (
    tester,
  ) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/device/log');
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.textContaining('local store ready'), findsOneWidget);
    await tearDownApp(tester, services);
  });

  testWidgets('privacy: research switch confirm → consent; delete → Welcome', (
    tester,
  ) async {
    setPhone(tester);
    final services = await pumpRoute(tester, '/privacy');
    await tester.tap(find.text('Research use'));
    await settle(tester);
    expect(find.text('Share data for research?'), findsOneWidget);
    await tester.tap(find.text('Share for research'));
    await settle(tester);
    final history = await tester.runAsync(
      () => services.privacy.watchConsentHistory().first,
    );
    expect(history!.first.granted, isTrue);
    await tester.tap(find.text('Delete my account'));
    await settle(tester);
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Delete account'));
    for (
      var i = 0;
      i < 5 && find.text('Take a moment.').evaluate().isEmpty;
      i++
    ) {
      await settle(tester);
    }
    expect(find.text('Take a moment.'), findsOneWidget);
    expect(await tester.runAsync(() => services.secure.accessToken), isNull);
    await tearDownApp(tester, services);
  });
}
