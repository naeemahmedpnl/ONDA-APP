import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 35 Sync your moments (`/device/sync`) — §10.13, ref 35.
class SyncDetailsScreen extends StatelessWidget {
  const SyncDetailsScreen({
    super.key,
    required this.vm,
    required this.onBack,
    required this.onAutoSyncChanged,
    required this.onMobileDataChanged,
    required this.onOpenLog,
  });

  final SyncDetailsViewModel vm;
  final VoidCallback onBack;
  final ValueChanged<bool> onAutoSyncChanged;
  final ValueChanged<bool> onMobileDataChanged;

  /// "Open sync log (demo view)" → `/device/log`.
  final VoidCallback onOpenLog;

  @override
  Widget build(BuildContext context) {
    final pct = (vm.progress * 100).round();
    return OndaPage(
      top: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OndaHeader(onBack: onBack, logoWidth: 160),
          const SizedBox(height: 10),
          const OndaTitle(
            'Sync your moments',
            subtitle: 'Moments sync when your phone is nearby.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
            gap: 6,
          ),
          const SizedBox(height: 16),
          OndaCard(
            padding: const EdgeInsets.fromLTRB(8, 12, 16, 14),
            child: Row(
              children: [
                const WearableIllustration(width: 104),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MergeSemantics(
                        child: Row(
                          children: [
                            const IconTile(
                              size: 40,
                              child: OndaIcon(
                                OndaIcons.sync,
                                size: 21,
                                color: OndaColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vm.syncing ? 'Syncing…' : 'Up to date',
                                    style: OndaText.title.copyWith(
                                      color: OndaColors.navy,
                                    ),
                                  ),
                                  Text(
                                    vm.syncing
                                        ? 'Keep your ONDA+ and phone nearby.'
                                        : 'Last synced ${vm.lastSyncedLabel}',
                                    style: OndaText.caption.copyWith(
                                      color: OndaColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (vm.syncing) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          label: 'Sync progress',
                          value: '$pct%',
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              Expanded(
                                child: OndaProgressBar(
                                  value: vm.progress,
                                  color: OndaColors.sky,
                                  height: 10,
                                ),
                              ),
                              const SizedBox(width: 10),
                              RowValue('$pct%'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${vm.synced} of ${vm.total} moments synced · about ${vm.timeLeftLabel} left',
                          style: OndaText.caption.copyWith(
                            color: OndaColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const OndaCard(
            padding: EdgeInsets.zero,
            child: ListRow(
              icon: OndaIcons.pulse,
              title: 'Moments',
              subtitle: 'The only data that syncs in the pilot',
              minHeight: 64,
              trailing: CheckCircle(
                size: 26,
                color: Color(0xFF22B5E8),
                semanticLabel: 'Included',
              ),
            ),
          ),
          const SizedBox(height: 12),
          OndaCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchRow(
                  title: 'Sync automatically',
                  subtitle: 'When your phone is nearby',
                  value: vm.autoSync,
                  onChanged: onAutoSyncChanged,
                ),
                const OndaDivider(indent: 16),
                SwitchRow(
                  title: 'Use mobile data',
                  subtitle: 'If Wi-Fi isn’t available',
                  value: vm.useMobileData,
                  onChanged: onMobileDataChanged,
                ),
              ],
            ),
          ),
          if (vm.recentSyncs.isNotEmpty) ...[
            const SizedBox(height: 12),
            OndaCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const IconTile(
                        size: 40,
                        child: OndaIcon(
                          OndaIcons.clock,
                          size: 21,
                          color: OndaColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Semantics(
                        header: true,
                        child: Text(
                          'Recent syncs',
                          style: OndaText.title.copyWith(
                            color: OndaColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < vm.recentSyncs.length && i < 3; i++)
                    Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: OndaColors.divider),
                        ),
                      ),
                      child: MergeSemantics(
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: OndaColors.successDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(vm.recentSyncs[i].label, style: _row),
                            ),
                            Text(
                              '${vm.recentSyncs[i].count} ${vm.recentSyncs[i].count == 1 ? 'moment' : 'moments'}',
                              style: _row.copyWith(color: OndaColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const Spacer(),
          const SizedBox(height: 8),
          OndaTextButton(
            label: 'Open sync log (demo view)',
            onPressed: onOpenLog,
          ),
        ],
      ),
    );
  }

  static const _row = TextStyle(
    fontFamily: OndaText.family,
    fontSize: 14,
    height: 20 / 14,
    color: OndaColors.navy,
  );
}
