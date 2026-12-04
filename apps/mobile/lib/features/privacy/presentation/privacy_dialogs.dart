import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// Delete dialog — copy verbatim from §10.17. Resolves true on "Delete
/// account".
Future<bool?> showDeleteAccountDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x660B1B33),
    builder: (ctx) => Dialog(
      backgroundColor: OndaColors.surface,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: OndaColors.navy),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: const Text(
                  'Delete your account?',
                  style: OndaText.title,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This removes your moments, pauses and check-ins from this phone and our servers. Some records may be kept where the law requires.',
                style: OndaText.bodySmall.copyWith(color: OndaColors.textMuted),
              ),
              const SizedBox(height: 20),
              DestructiveButton(
                label: 'Delete account',
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: 'Cancel',
                neutral: true,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Research consent confirm sheet (§10.17). Copy is an assumption — see
/// docs/OPEN_QUESTIONS.md. Resolves true when confirmed.
Future<bool?> showResearchConfirmSheet(
  BuildContext context, {
  required bool turningOn,
}) {
  return showOndaSheet<bool>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            turningOn
                ? 'Share data for research?'
                : 'Stop sharing for research?',
            style: OndaText.h2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          turningOn
              ? 'Your pseudonymised data will be shared with the research team. This is optional and separate from using the app. You can change this at any time.'
              : 'We’ll stop sharing your pseudonymised data with the research team. You can change this at any time.',
          style: OndaText.body.copyWith(color: OndaColors.textMuted),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: turningOn ? 'Share for research' : 'Stop sharing',
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ],
    ),
  );
}
