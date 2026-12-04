import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// 4 Privacy first (`/privacy-intro`) — §10.3, ref 04.
///
/// The app-use consent checkbox is required: Continue stays disabled until
/// it's ticked. No Skip.
class PrivacyIntroScreen extends StatefulWidget {
  const PrivacyIntroScreen({
    super.key,
    required this.onBack,
    required this.onOpenPrivacy,
    required this.onContinue,
    required this.onReviewDetails,
    this.submitting = false,
    this.initiallyAgreed = false,
  });

  final VoidCallback onBack;

  /// Any of the three rows → `/privacy`.
  final VoidCallback onOpenPrivacy;

  /// Continue → POST app consent → `/pair`. Only callable once agreed.
  final VoidCallback onContinue;

  /// "Review privacy details" → `/privacy`.
  final VoidCallback onReviewDetails;
  final bool submitting;
  final bool initiallyAgreed;

  @override
  State<PrivacyIntroScreen> createState() => _PrivacyIntroScreenState();
}

class _PrivacyIntroScreenState extends State<PrivacyIntroScreen> {
  late bool _agreed = widget.initiallyAgreed;

  @override
  Widget build(BuildContext context) {
    Widget card(OndaIcons icon, String title, String subtitle) => OndaCard(
      padding: EdgeInsets.zero,
      child: ListRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        chevron: true,
        minHeight: 60,
        titleStyle: OndaText.title.copyWith(fontSize: 15.5),
        onTap: widget.onOpenPrivacy,
      ),
    );
    return OndaPage(
      top: 8,
      bottom: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OndaHeader(
            onBack: widget.onBack,
            logoWidth: 150,
            trailing: const MetaLabel('Step 1 of 3'),
          ),
          const SizedBox(height: 14),
          const OndaTitle(
            'Your signals.\nYour choice.',
            subtitle: 'Your privacy comes first.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
            gap: 6,
          ),
          const SizedBox(height: 10),
          const Center(
            child: RingHero(
              outer: 148,
              ring: 136,
              ringStroke: 9,
              showDot: true,
              child: _ShieldLock(),
            ),
          ),
          const SizedBox(height: 8),
          card(
            OndaIcons.document,
            'Understand what we collect',
            'What’s needed and why.',
          ),
          const SizedBox(height: 8),
          card(
            OndaIcons.sliders,
            'Choose optional research',
            'A separate, optional choice.',
          ),
          const SizedBox(height: 8),
          card(
            OndaIcons.trash,
            'Control and delete your data',
            'Download or delete it any time.',
          ),
          const SizedBox(height: 10),
          MistCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: MergeSemantics(
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    const IconTile(
                      size: 50,
                      child: OndaIcon(
                        OndaIcons.building,
                        size: 24,
                        color: OndaColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(width: 1, color: OndaColors.borderStrong),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Your employer can’t see your data',
                            style: OndaText.rowTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Not your moments, not your physiological data.',
                            style: OndaText.caption.copyWith(
                              color: OndaColors.textBody,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          CheckboxRow(
            value: _agreed,
            onChanged: (v) => setState(() => _agreed = v),
            label: 'I agree to my data being used to run the app, as set out in the Privacy Notice.',
          ),
          const Spacer(),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Continue',
            loading: widget.submitting,
            onPressed: _agreed ? widget.onContinue : null,
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Review privacy details',
            onPressed: widget.onReviewDetails,
          ),
        ],
      ),
    );
  }
}

/// Shield with a lock, centred in the privacy ring (ref 04).
class _ShieldLock extends StatelessWidget {
  const _ShieldLock();
  @override
  Widget build(BuildContext context) => const Stack(
    alignment: Alignment.center,
    children: [
      Icon(Icons.shield_outlined, size: 50, color: Color(0xFF1A86C4)),
      Padding(
        padding: EdgeInsets.only(top: 2),
        child: Icon(Icons.lock_rounded, size: 19, color: Color(0xFF1A86C4)),
      ),
    ],
  );
}
