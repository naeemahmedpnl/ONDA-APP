import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 17 Pause complete (`/pause/complete`) — §10.15, ref 17. Deep blue.
class PauseCompleteScreen extends StatelessWidget {
  const PauseCompleteScreen({
    super.key,
    required this.paused,
    required this.breaths,
    required this.onContinue,
    required this.onTakeAnother,
  });

  /// Time spent pausing ("2:00").
  final Duration paused;

  /// Completed breaths ("12").
  final int breaths;

  /// "Continue" → `/pause/check-in`.
  final VoidCallback onContinue;

  /// "Take another moment" → `/pause/intro`.
  final VoidCallback onTakeAnother;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      dark: true,
      glowAt: 0.38,
      top: 16,
      bottom: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(onDeep: true, width: 176)),
          const SizedBox(height: 18),
          const OndaTitle(
            'Pause complete.',
            subtitle: 'You made space for yourself.',
            onDeep: true,
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 38,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
            subtitleStyle: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 19,
              height: 1.35,
              color: Color(0xFFD7F2FD),
            ),
            gap: 6,
          ),
          const Expanded(
            child: Center(
              child: RingHero(
                outer: 236,
                ring: 200,
                ringStroke: 14,
                dark: true,
                child: OndaIcon(
                  OndaIcons.check,
                  size: 46,
                  color: OndaColors.white,
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.timer_outlined,
                    value: formatMinSec(paused),
                    label: 'paused',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Tile(
                    icon: Icons.air_rounded,
                    value: '$breaths',
                    label: 'breaths',
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: _Tile(
                    icon: Icons.favorite_rounded,
                    value: 'Saved',
                    label: 'to your day',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          const Center(child: Mascot(height: 92, onBlue: true)),
          const SizedBox(height: 4),
          PrimaryButton(label: 'Continue', onPressed: onContinue),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Take another moment',
            onDeep: true,
            leading: const ButtonRing(size: 24, dot: false),
            onPressed: onTakeAnother,
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1FFFFFFF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF2CB7EC),
              ),
              child: Icon(icon, size: 22, color: OndaColors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: OndaText.tileStat.copyWith(
              fontSize: 20,
              color: OndaColors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: OndaText.micro.copyWith(
              fontSize: 13,
              color: const Color(0xFFD7F2FD),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
