import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/pause/domain/breathing_engine.dart' as engine;
import '../../features/pause/domain/checkin.dart';
import '../../features/pause/presentation/breathing_screen.dart';
import '../../features/pause/presentation/check_in_screen.dart';
import '../../features/pause/presentation/support_sheet.dart';
import '../../features/pause/presentation/view_models.dart';
import '../app_scope.dart';

/// Maps the engine's state onto the screen's view model.
BreathingViewModel breathingVmFor(engine.BreathingState s) =>
    BreathingViewModel(
      phase: s.phase == engine.BreathPhase.inhale
          ? BreathPhase.inhale
          : BreathPhase.exhale,
      countdown: s.secondsLeftInPhase,
      breathIndex: s.breathIndex,
      remaining: s.remaining,
      paused: s.isPaused,
      totalBreaths: s.pattern.breaths,
      inSec: s.pattern.inSec,
      outSec: s.pattern.outSec,
    );

/// `/pause/session` (15/16): one [engine.BreathingEngine] per visit. The
/// result is saved as a session (→ outbox), then 17 (complete) or 18
/// (ended early).
class BreathingPage extends StatefulWidget {
  const BreathingPage({super.key, this.momentEventId});
  final String? momentEventId;
  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage> {
  final _engine = engine.BreathingEngine();
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _engine.start();
    unawaited(_engine.result.then(_finished));
  }

  Future<void> _finished(engine.BreathingResult r) async {
    if (_left || !mounted) return;
    final pause = AppScope.servicesOf(context).pause;
    final session = await pause.saveSession(
      r,
      momentEventId: widget.momentEventId,
    );
    if (!mounted) return;
    _left = true;
    final secs = r.breathingTime.inSeconds;
    final minutes = (secs / 60).ceil().clamp(1, 99);
    if (r.endedEarly) {
      context.go(
        '/pause/check-in?session=${session.sessionId}&endedEarly=true&minutes=$minutes',
      );
    } else {
      context.go(
        '/pause/complete?session=${session.sessionId}&breaths=${r.completedBreaths}&secs=$secs',
      );
    }
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<engine.BreathingState>(
      stream: _engine.states,
      initialData: _engine.state,
      builder: (context, snap) => BreathingScreen(
        vm: breathingVmFor(snap.data ?? _engine.state),
        onPauseResume: _engine.togglePause,
        onEndSession: _engine.endEarly,
      ),
    );
  }
}

/// `/pause/check-in` (18): saves the answer with the session id → Home, or
/// the support sheet after "Worse".
class CheckInPage extends StatelessWidget {
  const CheckInPage({
    super.key,
    this.sessionId,
    required this.endedEarly,
    required this.minutes,
  });
  final String? sessionId;
  final bool endedEarly;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    return CheckInScreen(
      endedEarly: endedEarly,
      minutes: minutes,
      onAnswer: (choice) async {
        final answer = CheckinAnswer.values.byName(choice.name);
        await AppScope.servicesOf(context).pause
            .saveCheckin(answer, sessionId: sessionId);
        if (!context.mounted) return;
        if (answer.showsSupport) {
          await showSupportSheet(
            context,
            onBackHome: () => context.go('/home'),
            onTryAnother: () => context.go('/pause/intro'),
          );
        } else {
          context.go('/home');
        }
      },
    );
  }
}
