import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// Retention and consent history (`/privacy/history`) — §10.17 sub-screen:
/// a simple list of consents + retention placeholder text.
class ConsentHistoryScreen extends StatelessWidget {
  const ConsentHistoryScreen({
    super.key,
    required this.records,
    required this.onBack,
  });

  /// Newest first.
  final List<ConsentRecord> records;
  final VoidCallback onBack;

  static final _date = DateFormat('d MMM yyyy, HH:mm');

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
            child: const Text(
              'Retention and consent history',
              style: OndaText.h1,
            ),
          ),
          const SizedBox(height: 18),
          const SectionLabel('Retention'),
          const SizedBox(height: 6),
          OndaCard(
            child: Text(
              '[Retention schedule from ONDA+]',
              style: OndaText.bodySmall.copyWith(color: OndaColors.textBody),
            ),
          ),
          const SizedBox(height: 18),
          const SectionLabel('Consent history'),
          const SizedBox(height: 6),
          if (records.isEmpty)
            Text(
              'No consent records yet.',
              style: OndaText.caption.copyWith(color: OndaColors.textMuted),
            )
          else
            RowGroup(
              children: [
                for (final r in records)
                  ListRow(
                    title: r.purpose == 'research' ? 'Research use' : 'App use',
                    subtitle:
                        '${r.granted ? 'Agreed' : 'Withdrawn'} · version ${r.version}\n${_date.format(r.at)}',
                    minHeight: 62,
                    trailing: OndaChip(
                      label: r.granted ? 'On' : 'Off',
                      variant: r.granted
                          ? ChipVariant.success
                          : ChipVariant.neutral,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
