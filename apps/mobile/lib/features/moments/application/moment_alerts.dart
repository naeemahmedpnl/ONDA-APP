import 'dart:async';

import '../data/notification_service.dart';
import '../domain/moment.dart';

/// Decides how a [MomentNoticed] reaches the participant (§6.8):
/// app in foreground → [foregroundMoments] (Home banner / top snackbar with
/// "Open"); app in background → silent local notification.
class MomentAlerts {
  MomentAlerts({
    required Stream<MomentNoticed> moments,
    required this._notifier,
  }) {
    _sub = moments.listen(_onMoment);
  }

  final MomentNotifier _notifier;
  late final StreamSubscription<MomentNoticed> _sub;
  final _foreground = StreamController<MomentNoticed>.broadcast();
  bool _isForeground = true;

  /// Moments to show in-app (banner/snackbar) because the app is in front.
  Stream<MomentNoticed> get foregroundMoments => _foreground.stream;

  /// Notification taps → `/moment/:eventId`.
  Stream<String> get notificationTaps => _notifier.taps;

  bool get isForeground => _isForeground;

  /// Called from the app lifecycle (AppServices wires an AppLifecycleListener).
  void setForeground(bool value) => _isForeground = value;

  void _onMoment(MomentNoticed m) {
    if (_isForeground) {
      _foreground.add(m);
    } else {
      unawaited(_notifier.showMoment(m.eventId));
    }
  }

  Future<void> dispose() async {
    await _sub.cancel();
    await _foreground.close();
  }
}
