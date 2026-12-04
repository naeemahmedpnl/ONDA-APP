import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// Support sheet after "Worse" — §10.18 (no reference). ONDA+ decides the
/// real content before the pilot (decision #11).
class SupportSheet extends StatelessWidget {
  const SupportSheet({
    super.key,
    required this.onBackHome,
    required this.onTryAnother,
  });

  /// "Back to Home".
  final VoidCallback onBackHome;

  /// "Try another pause" → `/pause/intro`.
  final VoidCallback onTryAnother;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Center(child: Mascot(height: 96)),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: const Text(
            'You don’t have to manage this alone.',
            style: OndaText.h2,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Support options will be added here by ONDA+ before the pilot.',
          textAlign: TextAlign.center,
          style: OndaText.body.copyWith(color: OndaColors.textMuted),
        ),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Back to Home', onPressed: onBackHome),
        const SizedBox(height: 10),
        SecondaryButton(label: 'Try another pause', onPressed: onTryAnother),
      ],
    );
  }
}

/// Shows [SupportSheet]. The sheet closes itself before calling back.
Future<void> showSupportSheet(
  BuildContext context, {
  required VoidCallback onBackHome,
  required VoidCallback onTryAnother,
}) {
  return showOndaSheet<void>(
    context,
    builder: (ctx) => SupportSheet(
      onBackHome: () {
        Navigator.of(ctx).pop();
        onBackHome();
      },
      onTryAnother: () {
        Navigator.of(ctx).pop();
        onTryAnother();
      },
    ),
  );
}
