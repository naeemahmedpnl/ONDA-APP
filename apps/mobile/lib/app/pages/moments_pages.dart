import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/device/application/device_cubit.dart';
import '../../features/moments/data/moments_repository.dart';
import '../../features/moments/domain/moment.dart';
import '../../features/moments/domain/today.dart' as domain;
import '../../features/moments/presentation/home_screen.dart';
import '../../features/moments/presentation/moment_screen.dart';
import '../../features/moments/presentation/view_models.dart';
import '../app_scope.dart';

/// Home device pill (§10.7). Not nearby wins over stale warnings; when
/// linked, storage full beats battery low.
DevicePill devicePillFor(DeviceState s) {
  if (!s.isConnected) return const DevicePill(DevicePillKind.notNearby);
  if (s.bufferFull) return const DevicePill(DevicePillKind.storageFull);
  if (s.batteryLow) {
    return DevicePill(DevicePillKind.batteryLow, battery: s.battery ?? 0);
  }
  return DevicePill(DevicePillKind.connected, battery: s.battery ?? 0);
}

/// Domain "Today" row → presentation row. The domain already decided the
/// label ("Pause, 2 min") and chip ("Better"…); we map them onto the
/// screen's typed model.
TodayItem todayItemFor(domain.TodayItem d) => switch (d.kind) {
  domain.TodayItemKind.pause => TodayItem(
    at: d.at,
    kind: TodayItemKind.pause,
    pauseMinutes:
        int.tryParse(RegExp(r'\d+').firstMatch(d.label)?.group(0) ?? '') ?? 2,
    checkIn: switch (d.chip) {
      'Better' => TodayCheckIn.better,
      'Same' => TodayCheckIn.same,
      'Worse' => TodayCheckIn.worse,
      _ => null,
    },
  ),
  domain.TodayItemKind.skipped => TodayItem(
    at: d.at,
    kind: TodayItemKind.notNow,
  ),
  domain.TodayItemKind.away => TodayItem(at: d.at, kind: TodayItemKind.away),
};

HomeViewModel homeVmFor(HomeSnapshot? snap, DeviceState s) {
  final now = snap?.now ?? DateTime.now();
  final m = snap?.currentMoment;
  return HomeViewModel(
    pill: devicePillFor(s),
    date: now,
    momentsNoticed: snap?.counts.momentsNoticed ?? 0,
    pausesTaken: snap?.counts.pausesTaken ?? 0,
    banner: m == null
        ? null
        : MomentBannerVm(eventId: m.eventId, minutesAgo: m.minutesAgo(now)),
    items: [
      for (final i in snap?.today ?? const <domain.TodayItem>[])
        todayItemFor(i),
    ],
  );
}

/// `/home` (10): counts, Today list and moment banner from the local DB.
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Stream<HomeSnapshot>? _home;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _home ??= AppScope.servicesOf(context).moments.watchHome();
  }

  @override
  Widget build(BuildContext context) {
    final device = AppScope.servicesOf(context).device;
    return StreamBuilder<HomeSnapshot>(
      stream: _home,
      builder: (context, snap) => BlocBuilder<DeviceCubit, DeviceState>(
        bloc: device,
        builder: (context, s) => HomeScreen(
          vm: homeVmFor(snap.data, s),
          onOpenDevice: () => context.go('/device'),
          onOpenMoment: (id) => context.push('/moment/$id'),
          onTakeMoment: () => context.push('/pause/intro'),
        ),
      ),
    );
  }
}

/// `/moment/:eventId` (38). Not now → skipped → Home; Take a moment →
/// opened → `/pause/intro?moment=`.
class MomentPage extends StatefulWidget {
  const MomentPage({super.key, required this.eventId});
  final String eventId;
  @override
  State<MomentPage> createState() => _MomentPageState();
}

class _MomentPageState extends State<MomentPage> {
  Stream<Moment?>? _moment;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _moment ??= AppScope.servicesOf(context).moments
        .watchMoment(widget.eventId);
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moments = AppScope.servicesOf(context).moments;
    final id = widget.eventId;
    return StreamBuilder<Moment?>(
      stream: _moment,
      builder: (context, snap) => MomentScreen(
        eventId: id,
        minutesAgo: snap.data?.minutesAgo(DateTime.now()) ?? 0,
        onTakeMoment: () async {
          await moments.markOpened(id);
          if (context.mounted) context.go('/pause/intro?moment=$id');
        },
        onNotNow: () async {
          await moments.markSkipped(id);
          if (context.mounted) context.go('/home');
        },
      ),
    );
  }
}
