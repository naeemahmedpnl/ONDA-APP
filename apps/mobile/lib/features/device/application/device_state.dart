import 'package:equatable/equatable.dart';

import '../../sync/sync_engine.dart';
import '../domain/connection_status.dart';
import '../domain/messages.dart';
import '../domain/transport.dart';

export '../domain/connection_status.dart';

enum DeviceErrorKind {
  /// No wearable answered the scan.
  scanFailed,

  /// Pairing (connect / PAIR_REQUEST / PAIR_OK / HELLO) failed.
  pairFailed,

  /// Reconnect handshake failed (not range related).
  connectFailed,

  /// The wearable no longer knows this phone (it was reset): pair again.
  notBonded,

  /// The wearable sent an ERROR or an undecodable frame.
  protocol,
}

class DeviceError extends Equatable {
  const DeviceError(this.kind, this.message);
  final DeviceErrorKind kind;
  final String message;
  @override
  List<Object?> get props => [kind, message];
}

/// Everything the UI needs about the wearable (immutable).
class DeviceState extends Equatable {
  const DeviceState({
    this.status = ConnectionStatus.notPaired,
    this.deviceId,
    this.deviceName,
    this.firmware,
    this.isDemo = false,
    this.foundAdvert,
    this.wearableStatus,
    this.lastStatusAt,
    this.epoch,
    this.lastAckedSeq = 0,
    this.lastSavedSeq,
    this.lastSyncedAt,
    this.syncProgress = const SyncProgress(),
    this.clockOffsetMs,
    this.error,
    this.reconnectAttempt = 0,
    this.nextRetryAt,
    this.autoSync = true,
  });

  final ConnectionStatus status;

  /// e.g. "VW-01" (or "VW-01-DEMO" for the in-app simulated wearable).
  final String? deviceId;

  /// Always "ONDA+ wearable (virtual)" in the demo.
  final String? deviceName;
  final String? firmware;

  /// True when bonded to the in-process SimTransport wearable ("Skip to demo").
  final bool isDemo;

  /// The ADVERT found by the last scan (pair screen: "Found … · VW-01").
  final DeviceAdvert? foundAdvert;

  /// Last STATUS / HELLO_OK status (kept while out of range = "last known").
  final WearableStatus? wearableStatus;
  final DateTime? lastStatusAt;

  final int? epoch;
  final int lastAckedSeq;

  /// Highest seq saved on the phone (sync log "Last saved · Event #n").
  final int? lastSavedSeq;

  /// End of the last catch-up (SYNC_DONE).
  final DateTime? lastSyncedAt;

  /// Catch-up progress ("{a} of {b} moments synced").
  final SyncProgress syncProgress;

  /// phone − wearable clock from the last HELLO_OK.
  final int? clockOffsetMs;
  final DeviceError? error;

  /// Reconnect attempts since the link was lost, and when the next one runs.
  final int reconnectAttempt;
  final DateTime? nextRetryAt;

  /// "Sync automatically" switch (screen 35).
  final bool autoSync;

  // ---- convenience ----------------------------------------------------------
  bool get isPaired => status.isPaired;
  bool get isConnected => status.isLinkUp;
  bool get isSyncing => status == ConnectionStatus.syncing;
  bool get isOutOfRange => status == ConnectionStatus.outOfRange;
  int? get battery => wearableStatus?.battery;
  int? get bufferCount => wearableStatus?.bufferCount;
  int? get bufferCapacity => wearableStatus?.bufferCapacity;
  bool get bufferFull => wearableStatus?.bufferFull ?? false;
  bool get hapticsOn => wearableStatus?.hapticsOn ?? true;

  /// Battery warning threshold (demo choice: ≤ 20 %; see OPEN_QUESTIONS).
  static const batteryLowThreshold = 20;
  bool get batteryLow => battery != null && battery! <= batteryLowThreshold;

  /// Synced-moments progress for screen 35.
  int get syncReceived => syncProgress.received;
  int get syncExpected => syncProgress.expected;

  DeviceState copyWith({
    ConnectionStatus? status,
    String? deviceId,
    String? deviceName,
    String? firmware,
    bool? isDemo,
    DeviceAdvert? foundAdvert,
    bool clearFoundAdvert = false,
    WearableStatus? wearableStatus,
    DateTime? lastStatusAt,
    int? epoch,
    int? lastAckedSeq,
    int? lastSavedSeq,
    DateTime? lastSyncedAt,
    SyncProgress? syncProgress,
    int? clockOffsetMs,
    DeviceError? error,
    bool clearError = false,
    int? reconnectAttempt,
    DateTime? nextRetryAt,
    bool clearNextRetry = false,
    bool? autoSync,
  }) => DeviceState(
    status: status ?? this.status,
    deviceId: deviceId ?? this.deviceId,
    deviceName: deviceName ?? this.deviceName,
    firmware: firmware ?? this.firmware,
    isDemo: isDemo ?? this.isDemo,
    foundAdvert: clearFoundAdvert ? null : (foundAdvert ?? this.foundAdvert),
    wearableStatus: wearableStatus ?? this.wearableStatus,
    lastStatusAt: lastStatusAt ?? this.lastStatusAt,
    epoch: epoch ?? this.epoch,
    lastAckedSeq: lastAckedSeq ?? this.lastAckedSeq,
    lastSavedSeq: lastSavedSeq ?? this.lastSavedSeq,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    syncProgress: syncProgress ?? this.syncProgress,
    clockOffsetMs: clockOffsetMs ?? this.clockOffsetMs,
    error: clearError ? null : (error ?? this.error),
    reconnectAttempt: reconnectAttempt ?? this.reconnectAttempt,
    nextRetryAt: clearNextRetry ? null : (nextRetryAt ?? this.nextRetryAt),
    autoSync: autoSync ?? this.autoSync,
  );

  @override
  List<Object?> get props => [
    status,
    deviceId,
    deviceName,
    firmware,
    isDemo,
    foundAdvert,
    wearableStatus,
    lastStatusAt,
    epoch,
    lastAckedSeq,
    lastSavedSeq,
    lastSyncedAt,
    syncProgress,
    clockOffsetMs,
    error,
    reconnectAttempt,
    nextRetryAt,
    autoSync,
  ];
}
