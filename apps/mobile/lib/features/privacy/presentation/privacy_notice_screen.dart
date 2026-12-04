import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// Privacy Notice placeholder (`/privacy/notice`) — §10.17.
class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: BackButton44(onPressed: onBack),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: const Text('Privacy Notice', style: OndaText.h1),
          ),
          const SizedBox(height: 18),
          OndaCard(
            child: Text(
              '[Privacy Notice from ONDA+]',
              style: OndaText.bodySmall.copyWith(color: OndaColors.textBody),
            ),
          ),
        ],
      ),
    );
  }
}
