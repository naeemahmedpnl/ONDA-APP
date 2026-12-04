import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// 14 Take a moment (`/pause/intro?moment=`) — §10.9, ref 14. Deep blue.
class PauseIntroScreen extends StatelessWidget {
  const PauseIntroScreen({
    super.key,
    required this.onBack,
    required this.onBegin,
    required this.onNotNow,
    this.momentEventId,
  });

  final VoidCallback onBack;

  /// "Begin" → `/pause/session`.
  final VoidCallback onBegin;

  /// "Not now" → `/home`.
  final VoidCallback onNotNow;

  /// The moment this pause responds to, if any (from `?moment=`).
  final String? momentEventId;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      dark: true,
      glowAt: 0.33,
      top: 8,
      bottom: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OndaHeader(
            onBack: onBack,
            onDeep: true,
            logoWidth: 170,
            trailing: const MetaLabel(
              '2 minutes',
              color: OndaColors.onDeepMuted,
              fontSize: 14,
            ),
          ),
          const Expanded(
            child: Center(
              child: RingHero(
                outer: 290,
                ring: 262,
                ringStroke: 16,
                dark: true,
                child: Text(
                  'Take a\nmoment',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: OndaText.family,
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: OndaColors.white,
                  ),
                ),
              ),
            ),
          ),
          const OndaTitle(
            'Slow your breathing.',
            subtitle:
                'Breathe in for 4 seconds and out for 6, for a short guided pause.',
            onDeep: true,
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 34,
              height: 1.15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
            subtitleStyle: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 17,
              height: 1.4,
              color: Color(0xFFD3F1FD),
            ),
          ),
          const SizedBox(height: 16),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              OndaChip(
                label: '12 breaths',
                variant: ChipVariant.outlineDark,
                fontSize: 14,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              OndaChip(
                label: 'Demo pattern',
                variant: ChipVariant.outlineDark,
                fontSize: 14,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ],
          ),
          const SizedBox(height: 26),
          PrimaryButton(
            label: 'Begin',
            onDeep: true,
            height: 58,
            onPressed: onBegin,
          ),
          const SizedBox(height: 6),
          OndaTextButton(
            label: 'Not now',
            onDeep: true,
            onPressed: onNotNow,
            height: 48,
            fontSize: 16,
            color: OndaLook.onOceanLink,
          ),
        ],
      ),
    );
  }
}
