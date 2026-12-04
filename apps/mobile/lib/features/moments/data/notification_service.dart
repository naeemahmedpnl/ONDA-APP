import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows the moment notification (§6.8, §10.19). Abstract so the alert logic
/// can be tested without the plugin.
abstract class MomentNotifier {
  Future<void> init();

  /// Silent local notification; tapping it yields [eventId] on [taps].
  Future<void> showMoment(String eventId);

  /// Event ids of tapped notifications (→ `/moment/:eventId`).
  Stream<String> get taps;

  /// Event id of the notification that launched the app, if any.
  Future<String?> launchEventId();
}

/// flutter_local_notifications implementation.
class NotificationService implements MomentNotifier {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const title = 'Your ONDA+ noticed a change';
  static const body = 'Take a moment?';
  static const _channelId = 'moments';

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  bool _ready = false;
  int _nextId = 1;

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<void> init() async {
    if (_ready) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // Don't request during initialize(): on iOS that awaits the system
      // dialog, and AppServices.create awaits init(), so the first frame
      // would wait for the user's answer. Asked (unawaited) just below.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (r) {
          final p = r.payload;
          if (p != null && p.isNotEmpty) _taps.add(p);
        },
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      unawaited(
        _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true)
            .catchError((Object _) => null),
      );
      _ready = true;
    } on Object {
      // No notification support (e.g. tests, desktop): moments still show
      // as the in-app banner.
    }
  }

  @override
  Future<void> showMoment(String eventId) async {
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Moments',
        channelDescription: 'When your ONDA+ notices a change',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false,
        enableVibration: false,
        silent: true,
      ),
      iOS: DarwinNotificationDetails(presentSound: false, presentBadge: false),
    );
    await _plugin.show(
      id: _nextId++,
      title: title,
      body: body,
      notificationDetails: details,
      payload: eventId,
    );
  }

  @override
  Future<String?> launchEventId() async {
    if (!_ready) return null;
    try {
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) {
        return d?.notificationResponse?.payload;
      }
    } on Object {
      return null;
    }
    return null;
  }
}
