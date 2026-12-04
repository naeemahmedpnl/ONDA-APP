import 'package:flutter/widgets.dart';

import '../core/di/services.dart';

/// Whether the participant has redeemed an invite (holds a token). Drives the
/// router guard so tabs can't be reached without an account (§6.11).
class AuthGate extends ChangeNotifier {
  AuthGate(this._services);
  final AppServices _services;

  bool _hasAccount = false;
  bool get hasAccount => _hasAccount;

  Future<void> refresh() async {
    final v = await _services.onboarding.hasAccount;
    if (v != _hasAccount) {
      _hasAccount = v;
      notifyListeners();
    }
  }
}

/// Hands the composition root to the widget tree. Screens stay pure; the
/// small "page" widgets in `lib/app/pages/` read this and feed them.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.services,
    required this.gate,
    required this.useMobileData,
    required super.child,
  });

  final AppServices services;
  final AuthGate gate;

  /// "Use mobile data" (screen 35): stored locally only, never sent (§10.13).
  /// In-memory for the demo.
  final ValueNotifier<bool> useMobileData;

  static AppScope of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'AppScope missing above $context');
    return s!;
  }

  /// Shorthand for `AppScope.of(context).services`.
  static AppServices servicesOf(BuildContext context) => of(context).services;

  @override
  bool updateShouldNotify(AppScope old) =>
      services != old.services || gate != old.gate;
}

/// "Just now" · "{n} min ago" · "{n} h ago" · "{n} d ago".
String relativeAgo(DateTime? at, DateTime now, {String never = 'Not yet'}) {
  if (at == null) return never;
  final d = now.difference(at);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}
