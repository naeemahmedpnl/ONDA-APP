import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 38 Something has changed (`/moment/:eventId`) — §10.8, ref 38. Deep blue.
class MomentScreen extends StatelessWidget {
  const MomentScreen({
    super.key,
    required this.eventId,
    required this.minutesAgo,
    required this.onTakeMoment,
    required this.onNotNow,
  });

  final String eventId;
  final int minutesAgo;

  /// "Take a moment" → `/pause/intro?moment=:id`.
  final VoidCallback onTakeMoment;

  /// "Not now" → records skip → `/home`.
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      dark: true,
      backdrop: OndaBackdrop.night,
      glowAt: 0.4,
      top: 22,
      bottom: 32,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(onDeep: true, width: 200)),
          const SizedBox(height: 6),
          Center(
            child: MetaLabel(
              minutesAgoLabel(minutesAgo),
              color: OndaColors.onDeepMuted,
            ),
          ),
          const Expanded(
            child: Center(
              child: RingHero(
                outer: 300,
                ring: 232,
                ringStroke: 14,
                night: true,
              ),
            ),
          ),
          Semantics(
            header: true,
            child: const Text(
              'Something has changed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: OndaText.family,
                fontSize: 31,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: OndaColors.white,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Try slowing down your breathing.',
            textAlign: TextAlign.center,
            style: OndaText.body.copyWith(
              fontSize: 18,
              color: const Color(0xFF8CC4F2),
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: PrimaryButton(
              label: 'Take a moment',
              onDeep: true,
              foreground: OndaColors.navy,
              chevron: false,
              leading: const _PauseGlyph(),
              onPressed: onTakeMoment,
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            button: true,
            label: 'Not now',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onNotNow,
              child: const SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    'Not now',
                    style: TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8CC4F2),
                      decoration: TextDecoration.underline,
                      decorationColor: Color(0xFF8CC4F2),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'An invitation to pause, not a diagnosis.',
            textAlign: TextAlign.center,
            style: OndaText.micro.copyWith(color: OndaColors.onDeepMuted),
          ),
        ],
      ),
    );
  }
}

/// Pause bars in a cyan circle — leading icon of "Take a moment" (ref 38).
class _PauseGlyph extends StatelessWidget {
  const _PauseGlyph();
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFF1BA3D6), width: 2),
    ),
    child: const Icon(Icons.pause_rounded, size: 22, color: Color(0xFF1BA3D6)),
  );
}
