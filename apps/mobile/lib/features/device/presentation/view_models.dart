import 'package:equatable/equatable.dart';

/// Presentation-only view models for the device feature. The real state
/// (DeviceCubit, SyncEngine) is mapped onto these when wiring.

/// Pairing card / button state on screen 6 (§10.4).
enum PairStatus { idle, scanning, found, connecting, failed }

/// Wrist choice on screen 7 (stored locally; sent nowhere in the demo).
enum Wrist { left, right }

extension WristLabel on Wrist {
  String get label => this == Wrist.left ? 'Left wrist' : 'Right wrist';
}

/// Device tab (§10.11 connected / §10.12 out of range).
class DeviceViewModel extends Equatable {
  const DeviceViewModel({
    required this.connected,
    required this.battery,
    required this.savedOnDevice,
    required this.lastSyncedLabel,
    this.storageFull = false,
    this.batteryLow = false,
    this.hapticsOn = true,
    this.syncing = false,
    this.reconnecting = false,
  });

  /// true → "Your ONDA+ is connected." layout; false → 13 Works on its own.
  final bool connected;

  /// Battery percentage 0–100 (last known when out of range).
  final int battery;

  /// Events buffered on the wearable, waiting to sync (last known).
  final int savedOnDevice;

  /// "Just now", "42 min ago" …
  final String lastSyncedLabel;
  final bool storageFull;
  final bool batteryLow;
  final bool hapticsOn;

  /// Shows "Sync now" loading.
  final bool syncing;

  /// Shows "Reconnect" loading.
  final bool reconnecting;

  @override
  List<Object?> get props => [
    connected,
    battery,
    savedOnDevice,
    lastSyncedLabel,
    storageFull,
    batteryLow,
    hapticsOn,
    syncing,
    reconnecting,
  ];
}

/// One "Recent syncs" row on 35, e.g. ("Today, 09:21", 47).
class RecentSync extends Equatable {
  const RecentSync({required this.label, required this.count});
  final String label;
  final int count;
  @override
  List<Object?> get props => [label, count];
}

/// 35 Sync your moments (§10.13).
class SyncDetailsViewModel extends Equatable {
  const SyncDetailsViewModel({
    required this.syncing,
    this.synced = 0,
    this.total = 0,
    this.timeLeftLabel = '',
    this.lastSyncedLabel = '',
    this.autoSync = true,
    this.useMobileData = false,
    this.recentSyncs = const [],
  });

  /// true → "Syncing…" + progress; false → "Up to date" (bar hidden).
  final bool syncing;
  final int synced;
  final int total;

  /// "about 1 min left"'s "1 min".
  final String timeLeftLabel;

  /// Idle subtitle: "Last synced {lastSyncedLabel}".
  final String lastSyncedLabel;
  final bool autoSync;
  final bool useMobileData;

  /// Up to 3 shown.
  final List<RecentSync> recentSyncs;

  double get progress => total == 0 ? 0 : synced / total;

  @override
  List<Object?> get props => [
    syncing,
    synced,
    total,
    timeLeftLabel,
    lastSyncedLabel,
    autoSync,
    useMobileData,
    recentSyncs,
  ];
}

/// Colour class of a sync-log line (§10.14).
enum SyncLogDir { sent, received, ok, warning, info }

/// One sync-log line. [text] is everything after the time, e.g.
/// "→ TIME_SET 14:31:58". The leading arrow + message type is coloured by
/// [dir]; the rest uses the received colour.
class SyncLogLine extends Equatable {
  const SyncLogLine({
    required this.atMs,
    required this.dir,
    required this.text,
  });
  final int atMs;
  final SyncLogDir dir;
  final String text;
  @override
  List<Object?> get props => [atMs, dir, text];
}

/// Sync log (demo view) (§10.14).
class SyncLogViewModel extends Equatable {
  const SyncLogViewModel({
    required this.wearableConnected,
    required this.lastSavedSeq,
    required this.outboxWaiting,
    required this.serverOnline,
    required this.lines,
    this.replaying = false,
  });

  final bool wearableConnected;

  /// null → "—".
  final int? lastSavedSeq;
  final int outboxWaiting;
  final bool serverOnline;

  /// Oldest first; only the last 200 are shown.
  final List<SyncLogLine> lines;
  final bool replaying;

  @override
  List<Object?> get props => [
    wearableConnected,
    lastSavedSeq,
    outboxWaiting,
    serverOnline,
    lines,
    replaying,
  ];
}
