import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// 9 You're ready (`/ready`) — §10.6, ref 09.
class ReadyScreen extends StatelessWidget {
  const ReadyScreen({
    super.key,
    required this.onGoHome,
    required this.onTryDemo,
    this.demoLoading = false,
  });

  /// "Go to Home" → `/home`.
  final VoidCallback onGoHome;

  /// "Try a demo moment" → creates one SimTransport event and opens 38.
  final VoidCallback onTryDemo;
  final bool demoLoading;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      top: 16,
      bottom: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(width: 190)),
          const SizedBox(height: 10),
          const Center(
            child: RingHero(
              outer: 226,
              ring: 210,
              ringStroke: 14,
              showDot: true,
              child: OndaIcon(
                OndaIcons.check,
                size: 44,
                color: OndaColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const OndaTitle(
            'You’re ready.',
            subtitle: 'Your ONDA+ is yours to use, in your own way.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 42,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.4,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F6FA),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ButtonRing(
                    size: 24,
                    color: Color(0xFF22B5E3),
                    glow: Color(0x3322B5E3),
                  ),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'means “take a moment”',
                      style: TextStyle(
                        fontFamily: OndaText.family,
                        fontSize: 15,
                        height: 20 / 15,
                        fontWeight: FontWeight.w500,
                        color: OndaColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Expanded(
            child: Center(child: Mascot(height: 116)),
          ),
          PrimaryButton(label: 'Go to Home', onPressed: onGoHome),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Try a demo moment',
            onPressed: onTryDemo,
            loading: demoLoading,
          ),
          const SizedBox(height: 8),
          Text(
            'The demo uses sample data, not yours.',
            textAlign: TextAlign.center,
            style: OndaText.micro.copyWith(color: OndaColors.textMuted),
          ),
        ],
      ),
    );
  }
}
