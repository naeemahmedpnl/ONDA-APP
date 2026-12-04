import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/api/api_client.dart';
import '../../data/db/app_database.dart';
import '../../data/db/connection.dart';
import '../../data/secure/secure_store.dart';
import '../../features/device/application/device_cubit.dart';
import '../../features/device/data/sim_transport.dart';
import '../../features/device/data/ws_transport.dart';
import '../../features/device/domain/transport.dart';
import '../../features/moments/application/moment_alerts.dart';
import '../../features/moments/data/moments_repository.dart';
import '../../features/moments/data/notification_service.dart';
import '../../features/onboarding/data/onboarding_repository.dart';
import '../../features/pause/data/pause_repository.dart';
import '../../features/privacy/data/privacy_repository.dart';
import '../../features/sync/outbox_uploader.dart';
import '../../features/sync/sync_engine.dart';
import '../../features/sync/sync_history.dart';
import '../../features/sync/time_correction.dart';
import '../config.dart';
import '../logging/sync_logger.dart';

/// Device id of the in-app simulated wearable ("Skip to demo" / "Try a demo
/// moment"). Separate from VW-01 so the two never share a seq cursor.
const demoDeviceId = 'VW-01-DEMO';

/// The composition root: builds the whole data/domain/sync layer once and
/// hands the UI everything it needs. **This is the wiring contract for the UI.**
///
/// ```dart
/// final services = await AppServices.create(Config.fromEnvironment());
/// final start = await services.startRoute(); // '/welcome' | '/pair' | '/home'
/// runApp(MultiBlocProvider(providers: [
///   BlocProvider.value(value: services.device), // DeviceCubit
/// ], child: App(services: services, initialLocation: start)));
/// ```
///
/// Public API
/// * **Device / sync** — [device] (`DeviceCubit`, state = `DeviceState`):
///   `scanAndPair()`, `pairDemoDevice()`, `reconnectNow()`, `syncNow()`,
///   `triggerDemoMoment()`, `setAutoSync()`, `clearError()`.
///   [syncHistory] `.watchRecent()` → "Recent syncs" (screen 35).
/// * **Sync log screen** — [log] (`entries`, `stream`, `onEntry`),
///   [uploader] (`status` stream: waiting / parked / serverOnline;
///   `replayOutbox()`; `checkHealth()`), [replayOutbox].
/// * **Moments / Home** — [moments] (`watchHome()`, `watchToday()`,
///   `watchCounts()`, `watchCurrentMoment()`, `getMoment()`, `watchMoment()`,
///   `markOpened()`, `markSkipped()`); [alerts] (`foregroundMoments` → banner
///   or snackbar while in front; `notificationTaps` → `/moment/:eventId`);
///   [notifier] `launchEventId()` for a cold start from a notification.
/// * **Pause** — create a `BreathingEngine()` per session (pause/domain);
///   [pause] `saveSession(result, momentEventId:)`, `saveCheckin(answer, sessionId:)`.
/// * **Privacy** — [privacy] `setConsent()`, `watchConsent()`,
///   `watchConsentHistory()`, `exportToFile()` (share with share_plus);
///   [deleteAccount] (DELETE /me → wipe DB + secure storage → back to notPaired).
/// * **Onboarding** — [onboarding] `redeem(code)` (throws `InviteException`),
///   [startRoute].
/// * **Lifecycle** — [setForeground] is wired automatically to the app
///   lifecycle; [dispose] on shutdown.
/// * [databaseEncrypted] / [cipherVersion] say whether SQLCipher is active.
class AppServices {
  AppServices._({
    required this.config,
    required this.db,
    required this.databaseEncrypted,
    required this.cipherVersion,
    required this.secure,
    required this.api,
    required this.log,
    required this.time,
    required this.engine,
    required this.transport,
    required this.demoWearable,
    required this.demoTransport,
    required this.device,
    required this.uploader,
    required this.moments,
    required this.notifier,
    required this.alerts,
    required this.pause,
    required this.privacy,
    required this.onboarding,
    required this.syncHistory,
  });

  final Config config;
  final AppDatabase db;
  final bool databaseEncrypted;
  final String? cipherVersion;
  final SecureStore secure;
  final ApiClient api;
  final SyncLogger log;
  final TimeCorrection time;
  final SyncEngine engine;

  /// WebSocketTransport to `config.wearableWs` (or an override).
  final DeviceTransport transport;

  /// In-process simulated wearable ([demoDeviceId]) and its transport.
  final VirtualWearableSim demoWearable;
  final SimTransport demoTransport;

  final DeviceCubit device;
  final OutboxUploader uploader;
  final MomentsRepository moments;
  final MomentNotifier notifier;
  final MomentAlerts alerts;
  final PauseRepository pause;
  final PrivacyRepository privacy;
  final OnboardingRepository onboarding;
  final SyncHistoryRepository syncHistory;

  AppLifecycleListener? _lifecycle;

  /// Builds everything. Overrides exist for tests; the app passes none.
  ///
  /// With [autoStart] the uploader loop starts and, if a bond is stored, the
  /// DeviceCubit starts connecting immediately.
  static Future<AppServices> create(
    Config config, {
    AppDatabase? database,
    SecureKeyValue? secureStorage,
    ApiClient? api,
    DeviceTransport? transport,
    VirtualWearableSim? demoWearable,
    MomentNotifier? notifier,
    Stream<Object?>? connectivityChanges,
    DeviceTimings timings = const DeviceTimings(),
    Future<Directory> Function()? exportDirectory,
    bool bindLifecycle = true,
    bool autoStart = true,
  }) async {
    final secure = SecureStore(secureStorage ?? FlutterSecureKeyValue());

    AppDatabase db;
    var encrypted = false;
    String? cipher;
    if (database != null) {
      db = database;
    } else {
      // The iOS Keychain survives an app uninstall, but the app sandbox does
      // not. Without this check a reinstalled app would find the old token and
      // bond and skip onboarding. An install marker in the sandbox tells a
      // fresh install apart; on a fresh install we forget the old account.
      await _forgetAccountOnFreshInstall(secure);
      final key = await secure.databaseKey();
      final opened = await openEncryptedDatabase(
        name: config.databaseName,
        keyHex: key.keyHex,
        keyIsNew: key.created,
      );
      db = opened.db;
      encrypted = opened.encrypted;
      cipher = opened.cipherVersion;
    }

    final log = SyncLogger(dao: db.syncLogDao);
    await log.loadPersisted();
    log.info(
      encrypted
          ? 'local store encrypted (SQLCipher $cipher)'
          : database == null
          ? 'WARNING: local store NOT encrypted'
          : 'local store ready',
    );

    final apiClient =
        api ??
        ApiClient(
          baseUrl: config.apiBase,
          tokenProvider: () => secure.accessToken,
        );
    final time = TimeCorrection(log: log);
    final engine = SyncEngine(db: db, log: log, time: time);
    final wsTransport =
        transport ?? WebSocketTransport(Uri.parse(config.wearableWs));
    final sim = demoWearable ?? VirtualWearableSim(deviceId: demoDeviceId);
    final simTransport = SimTransport(sim);

    final device = DeviceCubit(
      transport: wsTransport,
      demoTransport: simTransport,
      secure: secure,
      db: db,
      engine: engine,
      time: time,
      api: apiClient,
      log: log,
      timings: timings,
    );

    Stream<Object?>? connectivity = connectivityChanges;
    if (connectivity == null) {
      try {
        connectivity = Connectivity().onConnectivityChanged;
      } on Object {
        connectivity = null;
      }
    }

    final uploader = OutboxUploader(
      db: db,
      api: apiClient,
      log: log,
      connectivityChanges: connectivity,
      canUpload: () async => (await secure.accessToken) != null,
    );

    final momentNotifier = notifier ?? NotificationService();
    await momentNotifier.init();
    final alerts = MomentAlerts(
      moments: engine.moments,
      notifier: momentNotifier,
    );

    final services = AppServices._(
      config: config,
      db: db,
      databaseEncrypted: encrypted,
      cipherVersion: cipher,
      secure: secure,
      api: apiClient,
      log: log,
      time: time,
      engine: engine,
      transport: wsTransport,
      demoWearable: sim,
      demoTransport: simTransport,
      device: device,
      uploader: uploader,
      moments: MomentsRepository(db),
      notifier: momentNotifier,
      alerts: alerts,
      pause: PauseRepository(db),
      privacy: PrivacyRepository(
        db: db,
        api: apiClient,
        secure: secure,
        log: log,
        exportDirectory: exportDirectory,
        onWiped: device.forget,
      ),
      onboarding: OnboardingRepository(api: apiClient, secure: secure),
      syncHistory: SyncHistoryRepository(db),
    );

    if (bindLifecycle) {
      try {
        services._lifecycle = AppLifecycleListener(
          onResume: () => services.setForeground(true),
          onPause: () => services.setForeground(false),
          onHide: () => services.setForeground(false),
          onShow: () => services.setForeground(true),
        );
      } on Object {
        // No binding (pure Dart tests).
      }
    }

    if (autoStart) {
      uploader.start();
      await device.start();
    }
    return services;
  }

  /// `/welcome` if no token, `/pair` if token but no bond, else `/home`.
  Future<String> startRoute() => onboarding.startRoute();

  /// Sync log "Replay outbox" (demo): re-POSTs the last 10 sent events.
  Future<ReplayResult> replayOutbox() => uploader.replayOutbox();

  /// Screen 33: DELETE /me, wipe local DB + secure storage, forget the device.
  Future<void> deleteAccount() => privacy.deleteAccount();

  /// Foreground: reconnect + in-app banners. Background: no reconnect timer,
  /// moments become local notifications.
  void setForeground(bool foreground) {
    alerts.setForeground(foreground);
    device.setForeground(foreground);
  }

  Future<void> dispose() async {
    _lifecycle?.dispose();
    await uploader.dispose();
    await device.close();
    await alerts.dispose();
    await engine.dispose();
    await log.dispose();
    demoWearable.dispose();
    await db.close();
  }
}

/// Clears the stored account and bond the first time the app runs after an
/// install (see the note in [AppServices.create]). The database key is kept:
/// there is no database file yet, so it is simply reused.
Future<void> _forgetAccountOnFreshInstall(SecureStore secure) async {
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  final marker = File(p.join(dir.path, '.onda-installed'));
  if (await marker.exists()) return;
  await secure.clearAccount();
  await marker.writeAsString(DateTime.now().toUtc().toIso8601String());
}
