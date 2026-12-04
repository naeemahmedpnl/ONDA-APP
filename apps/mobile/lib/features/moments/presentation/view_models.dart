import 'package:equatable/equatable.dart';

/// Device pill on Home (§10.7).
enum DevicePillKind { connected, notNearby, storageFull, batteryLow }

class DevicePill extends Equatable {
  const DevicePill(this.kind, {this.battery = 0});
  final DevicePillKind kind;
  final int battery;

  String get label => switch (kind) {
    DevicePillKind.connected => 'Connected · $battery%',
    DevicePillKind.notNearby => 'Not nearby',
    DevicePillKind.storageFull => 'Storage full',
    DevicePillKind.batteryLow => 'Battery low · $battery%',
  };

  bool get isOk => kind == DevicePillKind.connected;

  @override
  List<Object?> get props => [kind, battery];
}

/// Check-in result shown on a Home "Pause" row. null → "No check-in".
enum TodayCheckIn { better, same, worse }

enum TodayItemKind {
  /// "Pause, {n} min" + Better/Same/Worse/No check-in.
  pause,

  /// "Not now" + "Skipped".
  notNow,

  /// "Noticed while away" + "Saved".
  away,
}

/// One row in the Home "Today" list.
class TodayItem extends Equatable {
  const TodayItem({
    required this.at,
    required this.kind,
    this.pauseMinutes = 2,
    this.checkIn,
  });

  /// Corrected local time (shown HH:mm).
  final DateTime at;
  final TodayItemKind kind;
  final int pauseMinutes;
  final TodayCheckIn? checkIn;

  @override
  List<Object?> get props => [at, kind, pauseMinutes, checkIn];
}

/// Home moment banner — only when a moment < 5 min old is unhandled.
class MomentBannerVm extends Equatable {
  const MomentBannerVm({required this.eventId, required this.minutesAgo});
  final String eventId;
  final int minutesAgo;
  @override
  List<Object?> get props => [eventId, minutesAgo];
}

/// 10 Home (§10.7).
class HomeViewModel extends Equatable {
  const HomeViewModel({
    required this.pill,
    required this.date,
    required this.momentsNoticed,
    required this.pausesTaken,
    this.banner,
    this.items = const [],
  });

  final DevicePill pill;

  /// Today's date (formatted "EEEE, d MMMM").
  final DateTime date;
  final int momentsNoticed;
  final int pausesTaken;
  final MomentBannerVm? banner;

  /// Newest first; the screen shows at most 5.
  final List<TodayItem> items;

  @override
  List<Object?> get props => [
    pill,
    date,
    momentsNoticed,
    pausesTaken,
    banner,
    items,
  ];
}

/// "{n} min ago" with a sensible "Just now" for 0.
String minutesAgoLabel(int minutes) =>
    minutes <= 0 ? 'Just now' : '$minutes min ago';
