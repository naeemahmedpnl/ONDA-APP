import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 15/16 Breathing (`/pause/session`) — §10.10, refs 15 & 16. Deep blue.
///
/// A pure view of [vm]: it owns only the circle animation, which it derives
/// from phase + countdown + paused so any engine (demo ticker now, the real
/// BreathingEngine later) can drive it. Circle diameter 0.74 → 1.0 × 256
/// over the inhale and back over the exhale (easeInOut); no scaling when
/// the platform asks for reduced motion.
class BreathingScreen extends StatefulWidget {
  const BreathingScreen({
    super.key,
    required this.vm,
    required this.onPauseResume,
    required this.onEndSession,
  });

  final BreathingViewModel vm;

  /// "Pause" / "Resume".
  final VoidCallback onPauseResume;

  /// "End session" → `/pause/check-in` (endedEarly).
  final VoidCallback onEndSession;

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with SingleTickerProviderStateMixin {
  static const _minScale = 0.74;

  // Linear 0 (smallest) → 1 (largest); easeInOut is applied when mapping to size.
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: _startValue(widget.vm),
  );

  bool _reduceMotion = false;
  bool _announcedFirst = false;

  /// Where the circle should be right now given the countdown, so the
  /// animation can start correctly mid-phase.
  static double _startValue(BreathingViewModel vm) {
    final f = (vm.countdown / vm.phaseSec).clamp(
      0.0,
      1.0,
    ); // fraction of phase left
    return vm.phase == BreathPhase.inhale ? 1 - f : f;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_announcedFirst) {
      _announcedFirst = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _announce(widget.vm);
      });
    }
    _run();
  }

  @override
  void didUpdateWidget(BreathingScreen old) {
    super.didUpdateWidget(old);
    final v = widget.vm;
    final o = old.vm;
    final phaseChanged = v.phase != o.phase || v.breathIndex != o.breathIndex;
    if (phaseChanged) {
      _c.value = _startValue(v);
      _announce(v);
    }
    if (phaseChanged || v.paused != o.paused) _run();
  }

  void _run() {
    final v = widget.vm;
    if (_reduceMotion || v.paused) {
      _c.stop();
      return;
    }
    final target = v.phase == BreathPhase.inhale ? 1.0 : 0.0;
    final left = (target - _c.value).abs();
    if (left == 0) return;
    _c.animateTo(
      target,
      duration: Duration(milliseconds: (v.phaseSec * 1000 * left).round()),
      curve: Curves.linear,
    );
  }

  void _announce(BreathingViewModel v) {
    final msg = v.phase == BreathPhase.inhale
        ? 'Breathe in, ${v.inSec} seconds'
        : 'Breathe out, ${v.outSec} seconds';
    SemanticsService.sendAnnouncement(
      View.of(context),
      msg,
      Directionality.of(context),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vm;
    final inhale = v.phase == BreathPhase.inhale;
    final phaseLabel = inhale ? 'Breathe in' : 'Breathe out';
    return OndaPage(
      dark: true,
      glowAt: 0.42,
      top: 16,
      bottom: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(onDeep: true, width: 170)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Guided pause',
                style: TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: OndaColors.white,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '·',
                style: TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: OndaColors.onDeepMuted,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatMinSec(v.remaining)} left',
                style: const TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 17,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: OndaColors.onDeepMuted,
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: Semantics(
                liveRegion: true,
                label: '$phaseLabel, ${v.countdown} seconds',
                excludeSemantics: true,
                child: Container(
                  width: 318,
                  height: 318,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x33BFEFFF)),
                  ),
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, child) {
                      final scale = _reduceMotion
                          ? 1.0
                          : _minScale +
                                (1 - _minScale) *
                                    Curves.easeInOut.transform(_c.value);
                      final d = 282 * scale;
                      return GlowRing(
                        size: d,
                        band: d * 0.12,
                        child: Padding(
                          padding: EdgeInsets.all(d * 0.22),
                          child: child,
                        ),
                      );
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            phaseLabel,
                            style: const TextStyle(
                              fontFamily: OndaText.family,
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: OndaColors.white,
                            ),
                          ),
                          Text(
                            '${v.countdown}',
                            style: const TextStyle(
                              fontFamily: OndaText.family,
                              fontSize: 72,
                              height: 1.05,
                              fontWeight: FontWeight.w300,
                              color: OndaColors.white,
                            ),
                          ),
                          Text(
                            'SECONDS',
                            style: OndaText.overline.copyWith(
                              fontSize: 13,
                              letterSpacing: 3,
                              color: OndaColors.onDeepBody,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text(
            inhale
                ? 'Breathe in slowly through your nose.'
                : 'Let your shoulders drop as you breathe out.',
            textAlign: TextAlign.center,
            style: OndaText.body.copyWith(
              fontSize: 17,
              color: const Color(0xFFDDF4FD),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: BreathProgress(done: v.breathIndex, total: v.totalBreaths),
          ),
          const SizedBox(height: 8),
          Text(
            'Breath ${v.breathIndex} of ${v.totalBreaths} · in ${v.inSec} s, out ${v.outSec} s',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: OndaText.family,
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: OndaColors.onDeepMuted,
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: v.paused ? 'Resume' : 'Pause',
            onDeep: true,
            chevron: false,
            onPressed: widget.onPauseResume,
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'End session',
            onDeep: true,
            leading: Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x33FFFFFF),
              ),
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: OndaColors.white,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            onPressed: widget.onEndSession,
          ),
        ],
      ),
    );
  }
}
