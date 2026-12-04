import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_scope.dart';
import 'app/screen_tour.dart';
import 'core/config.dart';
import 'core/di/services.dart';

/// Reads the dart-defines (§3.2), builds the composition root and runs the
/// app at the start route (§6.11): `/welcome` without a token, `/pair` with
/// a token but no bond, else `/home`. A tap on a moment notification that
/// launched the app opens `/moment/:eventId` instead.
///
/// Dev-only defines:
///  * `START_ROUTE=/home` — override the start route.
///  * `SCREEN_TOUR=true`  — cycle through every route (for screenshots).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const startOverride = String.fromEnvironment('START_ROUTE');
  const tour = bool.fromEnvironment('SCREEN_TOUR');

  final services = await AppServices.create(Config.fromEnvironment());
  final gate = AuthGate(services);
  await gate.refresh();

  var start = startOverride.isNotEmpty
      ? startOverride
      : await services.startRoute();
  final launchEvent = await services.notifier.launchEventId();
  if (launchEvent != null && gate.hasAccount) start = '/moment/$launchEvent';

  runApp(
    OndaApp(
      services: services,
      gate: gate,
      initialLocation: start,
      onRouter: tour
          ? (r) => WidgetsBinding.instance.addPostFrameCallback(
              (_) => startScreenTour(r),
            )
          : null,
    ),
  );
}
