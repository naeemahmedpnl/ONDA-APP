/// Check-in answers (§6.10). `worse` → show the support sheet.
enum CheckinAnswer {
  better,
  same,
  worse,
  skipped;

  bool get showsSupport => this == worse;
}

/// A saved pause (§6.9 session record).
class PauseSession {
  const PauseSession({
    required this.sessionId,
    this.momentEventId,
    required this.startedAt,
    required this.endedAt,
    required this.plannedBreaths,
    required this.completedBreaths,
    required this.endedEarly,
    required this.inSec,
    required this.outSec,
  });

  final String sessionId;
  final String? momentEventId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int plannedBreaths;
  final int completedBreaths;
  final bool endedEarly;
  final int inSec;
  final int outSec;

  Duration get duration => endedAt.difference(startedAt);
}
