/// Chip colour of a Home "Today" row (§10.7, §9.4 chip variants).
enum ChipTone { success, info, worse, neutral, warning }

enum TodayItemKind {
  /// A breathing pause ("Pause, 2 min" + check-in chip).
  pause,

  /// A moment the participant dismissed ("Not now" + "Skipped").
  skipped,

  /// A stored event not acted on ("Noticed while away" + "Saved").
  away,
}

/// One row of the Home "Today" list.
class TodayItem {
  const TodayItem({
    required this.kind,
    required this.atMs,
    required this.label,
    required this.chip,
    required this.tone,
    required this.refId,
  });

  final TodayItemKind kind;

  /// Corrected event time / session start (ms since epoch).
  final int atMs;

  /// "Pause, 2 min" | "Not now" | "Noticed while away"
  final String label;

  /// "Better" | "Same" | "Worse" | "No check-in" | "Skipped" | "Saved"
  final String chip;
  final ChipTone tone;

  /// session_id for pauses, event_id otherwise.
  final String refId;

  DateTime get at => DateTime.fromMillisecondsSinceEpoch(atMs);

  @override
  bool operator ==(Object other) =>
      other is TodayItem &&
      other.kind == kind &&
      other.atMs == atMs &&
      other.label == label &&
      other.chip == chip &&
      other.tone == tone &&
      other.refId == refId;

  @override
  int get hashCode => Object.hash(kind, atMs, label, chip, tone, refId);

  @override
  String toString() => '$label · $chip';
}

/// Home stats card (§6.8).
class HomeCounts {
  const HomeCounts({required this.momentsNoticed, required this.pausesTaken});

  /// Events whose corrected time is today (local day).
  final int momentsNoticed;

  /// Sessions started today with ≥ 1 completed breath.
  final int pausesTaken;

  @override
  bool operator ==(Object other) =>
      other is HomeCounts &&
      other.momentsNoticed == momentsNoticed &&
      other.pausesTaken == pausesTaken;

  @override
  int get hashCode => Object.hash(momentsNoticed, pausesTaken);

  @override
  String toString() => 'HomeCounts($momentsNoticed, $pausesTaken)';
}
