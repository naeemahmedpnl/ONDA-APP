import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/di/services.dart';
import '../core/theme/theme.dart';
import 'app_scope.dart';
import 'moment_alert_host.dart';
import 'router.dart';

/// Root widget. Text scales with the system setting, capped at 130 % (§9.5).
class OndaApp extends StatefulWidget {
  const OndaApp({
    super.key,
    required this.services,
    required this.gate,
    this.initialLocation = '/welcome',
    this.onRouter,
  });

  final AppServices services;

  /// Must already be refreshed (so the first redirect is correct).
  final AuthGate gate;
  final String initialLocation;

  /// Dev hook (screen tour) — receives the router once built.
  final ValueChanged<GoRouter>? onRouter;

  @override
  State<OndaApp> createState() => _OndaAppState();
}

class _OndaAppState extends State<OndaApp> {
  late final GoRouter _router = buildRouter(
    gate: widget.gate,
    initialLocation: widget.initialLocation,
  );
  final _mobileData = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.onRouter?.call(_router);
  }

  @override
  void dispose() {
    _router.dispose();
    _mobileData.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      gate: widget.gate,
      useMobileData: _mobileData,
      child: MaterialApp.router(
        title: 'ONDA+ Pilot Preview',
        debugShowCheckedModeBanner: false,
        theme: buildOndaTheme(),
        routerConfig: _router,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3),
            ),
            child: MomentAlertHost(
              services: widget.services,
              router: _router,
              child: child!,
            ),
          );
        },
      ),
    );
  }
}
