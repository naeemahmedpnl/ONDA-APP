import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// DEV ONLY (`--dart-define=SCREEN_TOUR=true`): steps through every route
/// so simulator screenshots can be taken without tapping. Prints
/// `TOUR <n> <route>` to the console on each step.
const tourRoutes = <String>[
  '/welcome',
  '/invite',
  '/privacy-intro',
  '/pair',
  '/connect',
  '/ready',
  '/home',
  '/moment/demo-moment-1',
  '/pause/intro',
  '/pause/session',
  '/pause/complete',
  '/pause/check-in',
  '/device',
  '/device/sync',
  '/device/log',
  '/privacy',
  '/privacy/history',
  '/privacy/notice',
];

Timer startScreenTour(
  GoRouter router, {
  Duration step = const Duration(seconds: 6),
}) {
  var i = 0;
  void show() {
    final r = tourRoutes[i % tourRoutes.length];
    debugPrint('TOUR ${i % tourRoutes.length} $r');
    router.go(r);
    i++;
  }

  show();
  return Timer.periodic(step, (_) => show());
}
