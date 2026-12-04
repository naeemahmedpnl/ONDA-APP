import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/logging/sync_logger.dart';
import '../../features/device/application/device_cubit.dart';
import '../../features/device/presentation/connect_screen.dart';
import '../../features/device/presentation/device_screen.dart';
import '../../features/device/presentation/pair_screen.dart';
import '../../features/device/presentation/sync_details_screen.dart';
import '../../features/device/presentation/sync_log_screen.dart';
import '../../features/device/presentation/view_models.dart';
import '../../features/sync/outbox_uploader.dart';
import '../../features/sync/sync_history.dart';
import '../app_scope.dart';
import 'periodic.dart';

/// `/pair` (6): Connect → scan → PAIR_REQUEST/PAIR_OK → bond → `/connect`.
/// "Skip to demo" pairs with the in-app simulated wearable → `/ready`.
class PairPage extends StatefulWidget {
  const PairPage({super.key});
  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> {
  bool _attempting = false;
  bool _failed = false;

  Future<void> _run(
    Future<bool> Function(DeviceCubit d) pair,
    String next,
  ) async {
    final device = AppScope.servicesOf(context).device;
    setState(() {
      _attempting = true;
      _failed = false;
    });
    device.clearError();
    final ok = await pair(device);
    if (!mounted) return;
    setState(() {
      _attempting = false;
      _failed = !ok;
    });
    if (ok) context.go(next);
  }

  PairStatus _statusFor(DeviceState s) {
    if (_failed) return PairStatus.failed;
    if (!_attempting) return PairStatus.idle;
    return switch (s.status) {
      ConnectionStatus.scanning => PairStatus.scanning,
      // Advert found, pairing + HELLO handshake under way.
      _ => s.foundAdvert != null ? PairStatus.connecting : PairStatus.scanning,
    };
  }

  @override
  Widget build(BuildContext context) {
    final device = AppScope.servicesOf(context).device;
    return BlocBuilder<DeviceCubit, DeviceState>(
      bloc: device,
      builder: (context, s) => PairScreen(
        status: _statusFor(s),
        foundDeviceName: s.foundAdvert?.name ?? 'ONDA+ wearable (virtual)',
        foundDeviceId: s.foundAdvert?.deviceId ?? 'VW-01',
        onBack: () => context.go('/privacy-intro'),
        onConnect: () => _run((d) => d.scanAndPair(), '/connect'),
        onSkipToDemo: () => _run((d) => d.pairDemoDevice(), '/ready'),
      ),
    );
  }
}

/// `/connect` (7): real battery from STATUS / HELLO_OK.
class ConnectPage extends StatelessWidget {
  const ConnectPage({super.key});

  @override
  Widget build(BuildContext context) {
    final device = AppScope.servicesOf(context).device;
    return BlocBuilder<DeviceCubit, DeviceState>(
      bloc: device,
      buildWhen: (a, b) => a.battery != b.battery,
      builder: (context, s) => ConnectScreen(
        battery: s.battery ?? 0,
        onBack: () => context.go('/pair'),
        onContinue: () => context.go('/ready'),
        onNeedHelp: () => showPairHelpSheet(context),
      ),
    );
  }
}

/// Device tab: connected layout vs 13 "Works on its own" from DeviceCubit.
class DevicePage extends StatelessWidget {
  const DevicePage({super.key});

  static DeviceViewModel vmFor(DeviceState s, DateTime now) => DeviceViewModel(
    connected: s.isConnected,
    battery: s.battery ?? 0,
    savedOnDevice: s.bufferCount ?? 0,
    lastSyncedLabel: relativeAgo(s.lastSyncedAt, now),
    storageFull: s.bufferFull,
    batteryLow: s.batteryLow,
    hapticsOn: s.hapticsOn,
    syncing: s.isSyncing,
    reconnecting: s.status == ConnectionStatus.connecting,
  );

  @override
  Widget build(BuildContext context) {
    final device = AppScope.servicesOf(context).device;
    return PeriodicRebuild(
      builder: (context) => BlocBuilder<DeviceCubit, DeviceState>(
        bloc: device,
        builder: (context, s) => DeviceScreen(
          vm: vmFor(s, DateTime.now()),
          onSyncNow: () => unawaited(device.syncNow()),
          onReconnect: () => unawaited(device.reconnectNow()),
          onSyncDetails: () => context.push('/device/sync'),
        ),
      ),
    );
  }
}

/// `/device/sync` (35): live catch-up progress + local sync history.
class SyncDetailsPage extends StatelessWidget {
  const SyncDetailsPage({super.key});

  static final _hm = DateFormat('HH:mm');
  static final _dayHm = DateFormat('d MMM, HH:mm');

  /// "Today, 09:21" · "Yesterday, 18:03" · "12 Oct, 10:17".
  static String dayLabel(DateTime at, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(at.year, at.month, at.day);
    if (d == today) return 'Today, ${_hm.format(at)}';
    if (d == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_hm.format(at)}';
    }
    return _dayHm.format(at);
  }

  /// Rough remaining-time estimate for the progress caption.
  static String timeLeft(int remaining) {
    final secs = (remaining * 0.1).ceil();
    return secs < 60 ? '${secs < 1 ? 1 : secs} s' : '${(secs / 60).ceil()} min';
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final device = scope.services.device;
    return StreamBuilder<List<SyncHistoryEntry>>(
      stream: scope.services.syncHistory.watchRecent(),
      builder: (context, history) => ValueListenableBuilder<bool>(
        valueListenable: scope.useMobileData,
        builder: (context, mobile, _) => BlocBuilder<DeviceCubit, DeviceState>(
          bloc: device,
          builder: (context, s) {
            final now = DateTime.now();
            final total = s.syncExpected > s.syncReceived
                ? s.syncExpected
                : s.syncReceived;
            return SyncDetailsScreen(
              vm: SyncDetailsViewModel(
                syncing: s.isSyncing,
                synced: s.syncReceived,
                total: total,
                timeLeftLabel: timeLeft(total - s.syncReceived),
                lastSyncedLabel: s.lastSyncedAt == null
                    ? '—'
                    : dayLabel(s.lastSyncedAt!, now),
                autoSync: s.autoSync,
                useMobileData: mobile,
                recentSyncs: [
                  for (final h in history.data ?? const <SyncHistoryEntry>[])
                    RecentSync(label: dayLabel(h.at, now), count: h.count),
                ],
              ),
              onBack: () =>
                  context.canPop() ? context.pop() : context.go('/device'),
              onAutoSyncChanged: device.setAutoSync,
              onMobileDataChanged: (v) => scope.useMobileData.value = v,
              onOpenLog: () => context.push('/device/log'),
            );
          },
        ),
      ),
    );
  }
}

/// `/device/log`: the demo sync log + status grid + Replay outbox.
class SyncLogPage extends StatefulWidget {
  const SyncLogPage({super.key});
  @override
  State<SyncLogPage> createState() => _SyncLogPageState();
}

class _SyncLogPageState extends State<SyncLogPage> {
  bool _replaying = false;

  @override
  void initState() {
    super.initState();
    // Fresh Server status as soon as the screen opens (the uploader also
    // checks every 5 s).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(AppScope.servicesOf(context).uploader.checkHealth());
      }
    });
  }

  Future<void> _replay() async {
    if (_replaying) return; // two taps inside one frame
    setState(() => _replaying = true);
    try {
      await AppScope.servicesOf(context).replayOutbox();
    } on Object {
      // The uploader logs the failure in the sync log itself.
    } finally {
      if (mounted) setState(() => _replaying = false);
    }
  }

  static SyncLogDir _dir(LogDir d) => switch (d) {
    LogDir.sent => SyncLogDir.sent,
    LogDir.received => SyncLogDir.received,
    LogDir.ok => SyncLogDir.ok,
    LogDir.warning => SyncLogDir.warning,
    LogDir.info => SyncLogDir.info,
  };

  @override
  Widget build(BuildContext context) {
    final services = AppScope.servicesOf(context);
    return StreamBuilder<List<SyncLogEntry>>(
      stream: services.log.stream,
      initialData: services.log.entries,
      builder: (context, log) => StreamBuilder<OutboxStatus>(
        stream: services.uploader.status,
        initialData: services.uploader.currentStatus,
        builder: (context, outbox) => BlocBuilder<DeviceCubit, DeviceState>(
          bloc: services.device,
          builder: (context, s) => SyncLogScreen(
            vm: SyncLogViewModel(
              wearableConnected: s.isConnected,
              lastSavedSeq: s.lastSavedSeq,
              outboxWaiting: outbox.data?.waiting ?? 0,
              serverOnline: outbox.data?.serverOnline ?? false,
              replaying: _replaying,
              lines: [
                for (final e in log.data ?? const <SyncLogEntry>[])
                  SyncLogLine(atMs: e.atMs, dir: _dir(e.dir), text: e.text),
              ],
            ),
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/device/sync'),
            onReplayOutbox: _replay,
          ),
        ),
      ),
    );
  }
}
