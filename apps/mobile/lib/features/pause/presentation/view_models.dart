import 'package:equatable/equatable.dart';

enum BreathPhase { inhale, exhale }

/// Everything the breathing screen (15/16) needs for one frame (§6.9).
/// Driven by the local demo ticker for now; the real BreathingEngine maps
/// onto this later.
class BreathingViewModel extends Equatable {
  const BreathingViewModel({
    required this.phase,
    required this.countdown,
    required this.breathIndex,
    required this.remaining,
    this.paused = false,
    this.totalBreaths = 12,
    this.inSec = 4,
    this.outSec = 6,
  });

  final BreathPhase phase;

  /// Per-phase countdown in whole seconds (4→1 or 6→1).
  final int countdown;

  /// Current breath, 1-based (1…[totalBreaths]).
  final int breathIndex;

  /// Total time left in the session.
  final Duration remaining;
  final bool paused;
  final int totalBreaths;
  final int inSec;
  final int outSec;

  int get phaseSec => phase == BreathPhase.inhale ? inSec : outSec;

  @override
  List<Object?> get props => [
    phase,
    countdown,
    breathIndex,
    remaining,
    paused,
    totalBreaths,
    inSec,
    outSec,
  ];
}

/// Check-in answers (§6.10).
enum CheckInChoice { better, same, worse, skipped }

/// "m:ss" for durations (2:00, 1:24).
String formatMinSec(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
