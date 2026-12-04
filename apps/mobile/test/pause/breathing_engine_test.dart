import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/features/pause/domain/breathing_engine.dart';

/// §6.9 / M7: breathing timing with a fake clock.
void main() {
  test('demo pattern: in 4 s, out 6 s, 12 breaths = 2:00', () {
    const p = BreathPattern.demo;
    expect((p.inSec, p.outSec, p.breaths), (4, 6, 12));
    expect(p.total, const Duration(minutes: 2));
  });

  test('12 × 10 s = 120 s: phases, countdowns, breath index, remaining', () {
    fakeAsync((async) {
      final engine = BreathingEngine()..start();
      final s0 = engine.state;
      expect(
        (s0.phase, s0.secondsLeftInPhase, s0.breathIndex),
        (BreathPhase.inhale, 4, 1),
      );
      expect(s0.remainingLabel, '2:00');

      // Inhale countdown 4 → 1.
      final inhale = <int>[];
      for (var i = 0; i < 4; i++) {
        inhale.add(engine.state.secondsLeftInPhase);
        async.elapse(const Duration(seconds: 1));
      }
      expect(inhale, [4, 3, 2, 1]);
      // Exhale countdown 6 → 1.
      expect(engine.state.phase, BreathPhase.exhale);
      final exhale = <int>[];
      for (var i = 0; i < 6; i++) {
        exhale.add(engine.state.secondsLeftInPhase);
        async.elapse(const Duration(seconds: 1));
      }
      expect(exhale, [6, 5, 4, 3, 2, 1]);
      expect(engine.state.phase, BreathPhase.inhale);
      expect(engine.state.breathIndex, 2);
      expect(engine.state.completedBreaths, 1);
      expect(engine.state.remainingLabel, '1:50');

      async.elapse(const Duration(seconds: 105)); // t = 115 s
      expect(engine.state.breathIndex, 12);
      expect(engine.state.isComplete, isFalse);
      expect(engine.state.remainingLabel, '0:05');

      BreathingResult? result;
      engine.result.then((r) => result = r);
      async.elapse(const Duration(seconds: 5)); // t = 120 s
      async.flushMicrotasks();
      expect(engine.state.isComplete, isTrue);
      expect(engine.state.completedBreaths, 12);
      expect(engine.state.remainingLabel, '0:00');
      expect(result, isNotNull);
      expect(result!.completedBreaths, 12);
      expect(result!.endedEarly, isFalse);
      expect(
        result!.endedAt.difference(result!.startedAt),
        const Duration(seconds: 120),
      );
      expect(result!.breathingTime, const Duration(seconds: 120));
      engine.dispose();
    });
  });

  test('state stream: phase changes 24 times, completes once', () {
    fakeAsync((async) {
      final engine = BreathingEngine();
      final states = <BreathingState>[];
      engine.states.listen(states.add);
      engine.start();
      async.elapse(const Duration(seconds: 121));
      final phases = <BreathPhase>[];
      for (final s in states.where((s) => !s.isComplete)) {
        if (phases.isEmpty || phases.last != s.phase) phases.add(s.phase);
      }
      expect(phases.length, 24);
      expect(states.where((s) => s.isComplete), hasLength(1));
      expect(states.first.announcement, 'Breathe in, 4 seconds');
      expect(
        states.firstWhere((s) => s.phase == BreathPhase.exhale).announcement,
        'Breathe out, 6 seconds',
      );
      engine.dispose();
    });
  });

  test('pause freezes everything; resume continues where it stopped', () {
    fakeAsync((async) {
      final engine = BreathingEngine()..start();
      async.elapse(const Duration(seconds: 7)); // breath 1, exhale, 3 s left
      engine.pause();
      final frozen = engine.state;
      expect(frozen.isPaused, isTrue);
      expect(
        (frozen.phase, frozen.secondsLeftInPhase, frozen.breathIndex),
        (BreathPhase.exhale, 3, 1),
      );
      expect(frozen.remainingLabel, '1:53');

      async.elapse(const Duration(minutes: 5));
      expect(engine.state, frozen, reason: 'nothing moves while paused');

      engine.resume();
      async.elapse(const Duration(seconds: 3));
      expect(
        (engine.state.phase, engine.state.breathIndex),
        (BreathPhase.inhale, 2),
      );

      BreathingResult? result;
      engine.result.then((r) => result = r);
      async.elapse(const Duration(seconds: 110));
      async.flushMicrotasks();
      expect(result!.completedBreaths, 12);
      expect(
        result!.breathingTime,
        const Duration(seconds: 120),
        reason: 'paused time excluded',
      );
      expect(
        result!.endedAt.difference(result!.startedAt),
        const Duration(seconds: 420),
      );
      engine.dispose();
    });
  });

  test('end early → endedEarly with the breaths completed so far', () {
    fakeAsync((async) {
      final engine = BreathingEngine()..start();
      BreathingResult? result;
      engine.result.then((r) => result = r);
      async.elapse(const Duration(seconds: 35)); // 3 full breaths + 5 s
      engine.endEarly();
      async.flushMicrotasks();
      expect(engine.state.endedEarly, isTrue);
      expect(engine.state.isRunning, isFalse);
      expect(result!.endedEarly, isTrue);
      expect(result!.completedBreaths, 3);
      async.elapse(const Duration(minutes: 3));
      expect(engine.state.completedBreaths, 3, reason: 'stopped');
      engine.dispose();
    });
  });

  test('formatMmSs rounds up to whole seconds', () {
    expect(
      BreathingState.formatMmSs(const Duration(milliseconds: 119001)),
      '2:00',
    );
    expect(BreathingState.formatMmSs(const Duration(seconds: 65)), '1:05');
    expect(BreathingState.formatMmSs(Duration.zero), '0:00');
  });
}
