import 'dart:async';

import 'package:clock/clock.dart';

/// Breathing pattern. [BreathPattern.demo] is the **demo pattern**
/// (in 4 s, out 6 s, 12 breaths = 2:00) — ONDA+ will confirm the real one.
class BreathPattern {
  const BreathPattern({
    required this.inSec,
    required this.outSec,
    required this.breaths,
  });

  /// Demo pattern (§6.9). ONDA+ to confirm.
  static const demo = BreathPattern(inSec: 4, outSec: 6, breaths: 12);

  final int inSec;
  final int outSec;
  final int breaths;

  int get breathSec => inSec + outSec;
  Duration get total => Duration(seconds: breathSec * breaths);
}

enum BreathPhase { inhale, exhale }

/// Immutable snapshot driving screens 15/16.
class BreathingState {
  const BreathingState({
    required this.pattern,
    required this.elapsed,
    required this.phase,
    required this.secondsLeftInPhase,
    required this.breathIndex,
    required this.completedBreaths,
    required this.isRunning,
    required this.isPaused,
    required this.isComplete,
    required this.endedEarly,
  });

  final BreathPattern pattern;

  /// Breathing time so far (excludes paused time).
  final Duration elapsed;
  final BreathPhase phase;

  /// Countdown shown in the circle: 4→1 on the inhale, 6→1 on the exhale.
  final int secondsLeftInPhase;

  /// Current breath, 1-based (1…12).
  final int breathIndex;

  /// Fully completed breaths (0…12).
  final int completedBreaths;
  final bool isRunning;
  final bool isPaused;
  final bool isComplete;
  final bool endedEarly;

  bool get isFinished => isComplete || endedEarly;

  Duration get remaining {
    final r = pattern.total - elapsed;
    return r.isNegative ? Duration.zero : r;
  }

  /// "m:ss left" (screen 15/16 header) — whole seconds, rounded up.
  String get remainingLabel => formatMmSs(remaining);

  /// 0→1 progress through the current phase (for the circle scale; the UI
  /// should animate per phase and skip scaling when animations are disabled).
  double get phaseProgress {
    if (isComplete) return 1;
    final ms = elapsed.inMilliseconds % (pattern.breathSec * 1000);
    final inMs = pattern.inSec * 1000;
    return phase == BreathPhase.inhale
        ? ms / inMs
        : (ms - inMs) / (pattern.outSec * 1000);
  }

  /// Screen-reader announcement for phase changes ("Breathe in, 4 seconds").
  String get announcement => phase == BreathPhase.inhale
      ? 'Breathe in, ${pattern.inSec} seconds'
      : 'Breathe out, ${pattern.outSec} seconds';

  static String formatMmSs(Duration d) {
    final secs = (d.inMilliseconds / 1000).ceil();
    return '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) =>
      other is BreathingState &&
      other.phase == phase &&
      other.secondsLeftInPhase == secondsLeftInPhase &&
      other.breathIndex == breathIndex &&
      other.completedBreaths == completedBreaths &&
      other.isRunning == isRunning &&
      other.isPaused == isPaused &&
      other.isComplete == isComplete &&
      other.endedEarly == endedEarly &&
      other.remainingLabel == remainingLabel;

  @override
  int get hashCode => Object.hash(
    phase,
    secondsLeftInPhase,
    breathIndex,
    completedBreaths,
    isRunning,
    isPaused,
    isComplete,
    endedEarly,
    remainingLabel,
  );

  @override
  String toString() =>
      'Breath $breathIndex ${phase.name} $secondsLeftInPhase · $remainingLabel left'
      '${isPaused ? ' (paused)' : ''}${isComplete ? ' (complete)' : ''}${endedEarly ? ' (ended early)' : ''}';
}

/// What a finished pause produced (saved by PauseRepository).
class BreathingResult {
  const BreathingResult({
    required this.startedAt,
    required this.endedAt,
    required this.completedBreaths,
    required this.endedEarly,
    required this.pattern,
    required this.breathingTime,
  });
  final DateTime startedAt;
  final DateTime endedAt;
  final int completedBreaths;
  final bool endedEarly;
  final BreathPattern pattern;

  /// Time actually spent breathing (excludes pauses) — the "{m:ss} paused" tile.
  final Duration breathingTime;
}

/// Guided breathing ticker (§6.9). Time comes from `package:clock` and timers,
/// so tests drive it with `fakeAsync`; the UI only renders [states].
class BreathingEngine {
  BreathingEngine({
    this.pattern = BreathPattern.demo,
    this.tick = const Duration(milliseconds: 100),
  });

  final BreathPattern pattern;
  final Duration tick;

  final _ctrl = StreamController<BreathingState>.broadcast(sync: true);
  final _done = Completer<BreathingResult>();
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  DateTime? _runningSince;
  DateTime? _startedAt;
  bool _paused = false;
  bool _complete = false;
  bool _endedEarly = false;
  BreathingState? _last;

  Stream<BreathingState> get states => _ctrl.stream;

  /// Completes when the session completes or is ended early.
  Future<BreathingResult> get result => _done.future;

  BreathingState get state => _snapshot();

  void start() {
    if (_startedAt != null) return;
    _startedAt = clock.now();
    _runningSince = _startedAt;
    _timer = Timer.periodic(tick, (_) => _onTick());
    _publish();
  }

  /// Freezes everything (button becomes "Resume").
  void pause() {
    if (_paused || _runningSince == null || _isFinished) return;
    _elapsed += clock.now().difference(_runningSince!);
    _runningSince = null;
    _paused = true;
    _timer?.cancel();
    _publish();
  }

  void resume() {
    if (!_paused || _isFinished) return;
    _paused = false;
    _runningSince = clock.now();
    _timer = Timer.periodic(tick, (_) => _onTick());
    _publish();
  }

  void togglePause() => _paused ? resume() : pause();

  /// "End session" → saved with endedEarly = true.
  void endEarly() {
    if (_isFinished || _startedAt == null) return;
    _accumulate();
    _endedEarly = true;
    _finish();
  }

  bool get _isFinished => _complete || _endedEarly;

  void _onTick() {
    _accumulate();
    if (_elapsed >= pattern.total) {
      _elapsed = pattern.total;
      _complete = true;
      _finish();
      return;
    }
    _publish();
  }

  void _accumulate() {
    final since = _runningSince;
    if (since == null) return;
    final now = clock.now();
    _elapsed += now.difference(since);
    _runningSince = now;
  }

  void _finish() {
    _timer?.cancel();
    _runningSince = null;
    final s = _snapshot();
    _publish(force: true);
    if (!_done.isCompleted) {
      _done.complete(
        BreathingResult(
          startedAt: _startedAt!,
          endedAt: clock.now(),
          completedBreaths: s.completedBreaths,
          endedEarly: _endedEarly,
          pattern: pattern,
          breathingTime: _elapsed,
        ),
      );
    }
  }

  BreathingState _snapshot() {
    final breathMs = pattern.breathSec * 1000;
    final inMs = pattern.inSec * 1000;
    final total = pattern.total.inMilliseconds;
    var e = _elapsed.inMilliseconds;
    final since = _runningSince;
    if (since != null) e += clock.now().difference(since).inMilliseconds;
    if (e > total) e = total;

    final complete = _complete || e >= total;
    final completed = complete ? pattern.breaths : e ~/ breathMs;
    final index = complete ? pattern.breaths : (e ~/ breathMs) + 1;
    final within = complete ? breathMs : e % breathMs;
    final inhale = !complete && within < inMs;
    final phaseLeftMs = inhale ? inMs - within : breathMs - within;
    final secondsLeft = complete ? 0 : (phaseLeftMs / 1000).ceil();

    return BreathingState(
      pattern: pattern,
      elapsed: Duration(milliseconds: e),
      phase: inhale ? BreathPhase.inhale : BreathPhase.exhale,
      secondsLeftInPhase: secondsLeft,
      breathIndex: index,
      completedBreaths: completed,
      isRunning: _startedAt != null && !_paused && !_isFinished,
      isPaused: _paused,
      isComplete: complete,
      endedEarly: _endedEarly,
    );
  }

  void _publish({bool force = false}) {
    final s = _snapshot();
    if (!force && s == _last) return;
    _last = s;
    if (!_ctrl.isClosed) _ctrl.add(s);
  }

  void dispose() {
    _timer?.cancel();
    unawaited(_ctrl.close());
  }
}
