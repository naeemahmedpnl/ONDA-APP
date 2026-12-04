import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// 2 Welcome (`/welcome`) — §10.1, ref 02.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
    required this.onHaveAccount,
  });

  /// "Get started" → `/invite`.
  final VoidCallback onGetStarted;

  /// "I already have an account" → `/invite` (same flow in the demo).
  final VoidCallback onHaveAccount;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      top: 16,
      bottom: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(width: 206)),
          const SizedBox(height: 8),
          const Center(
            child: OndaChip(
              label: 'Invite-only pilot',
              variant: ChipVariant.info,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: RingHero(
              outer: 264,
              ring: 226,
              ringStroke: 14,
              showDot: true,
            ),
          ),
          const SizedBox(height: 18),
          const OndaTitle(
            'Take a moment.',
            subtitle:
                'ONDA+ helps you notice changes in your body’s signals and gives you a moment to respond.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 42,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.4,
            ),
            gap: 14,
          ),
          const SizedBox(height: 26),
          PrimaryButton(
            label: 'Get started',
            onPressed: onGetStarted,
            leading: const ButtonRing(size: 26),
            height: 60,
          ),
          const SizedBox(height: 8),
          OndaTextButton(
            label: 'I already have an account',
            onPressed: onHaveAccount,
            height: 48,
            fontSize: 16,
            color: OndaColors.primary,
          ),
          const Spacer(),
          // The wristband peeks up from the waves at the bottom (ref 02).
          const ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 0.62,
              child: WearableIllustration(width: 200),
            ),
          ),
        ],
      ),
    );
  }
}
