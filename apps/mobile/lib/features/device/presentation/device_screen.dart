import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// Device tab (`/device`) — §10.11 when connected, §10.12 (ref 13) when the
/// phone is out of range. Rendered inside the tab shell (no tab bar here).
class DeviceScreen extends StatelessWidget {
  const DeviceScreen({
    super.key,
    required this.vm,
    required this.onSyncNow,
    required this.onReconnect,
    required this.onSyncDetails,
  });

  final DeviceViewModel vm;

  /// Connected: "Sync now" (sends REQ_SINCE).
  final VoidCallback onSyncNow;

  /// Out of range: "Reconnect" (forces a reconnect attempt).
  final VoidCallback onReconnect;

  /// "Sync details" → `/device/sync`.
  final VoidCallback onSyncDetails;

  @override
  Widget build(BuildContext context) {
    final c = vm.connected;
    Widget row(Widget r) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: OndaCard(padding: EdgeInsets.zero, child: r),
    );
    return OndaPage(
      inTabShell: true,
      top: 8,
      bottom: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OndaHeader(logoWidth: 168),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      'Device',
                      style: TextStyle(
                        fontFamily: OndaText.family,
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: OndaColors.navy,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OndaChip(
                  label: c ? 'Connected' : 'Phone not nearby',
                  variant: c ? ChipVariant.success : ChipVariant.warning,
                  dot: true,
                  fontSize: 13,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: PulseRings(
              size: 184,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  const WearableIllustration(width: 136),
                  if (!c)
                    Positioned(
                      right: -10,
                      bottom: 10,
                      child: Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF2FAFE),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x4D5CCBF0),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: const OndaIcon(
                          OndaIcons.phoneOff,
                          size: 30,
                          color: Color(0xFF1FA9DB),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          MistCard(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
            child: MergeSemantics(
              child: Row(
                children: [
                  const Mascot(height: 70),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c ? 'Your ONDA+ is connected.' : 'Works on its own.',
                          style: OndaText.title.copyWith(
                            fontSize: 17,
                            color: OndaColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c ? 'New moments arrive as they happen.' : 'Your ONDA+ keeps noticing changes and giving gentle cues while your phone is away.',
                          style: OndaText.caption.copyWith(
                            fontSize: 13.5,
                            height: 1.4,
                            color: OndaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (vm.storageFull) ...[
            const SizedBox(height: 10),
            const WarningBanner(
              text:
                  'Your ONDA+ storage is full. Bring your phone close to sync.',
              icon: OndaIcons.database,
            ),
          ],
          if (vm.batteryLow) ...[
            const SizedBox(height: 10),
            WarningBanner(
              text: 'Battery low (${vm.battery}%). Charge your ONDA+ soon.',
              icon: OndaIcons.battery,
            ),
          ],
          const SizedBox(height: 8),
          if (c)
            row(
              ListRow(
                icon: OndaIcons.battery,
                title: 'Battery',
                minHeight: 52,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OndaProgressBar(
                      value: vm.battery / 100,
                      width: 60,
                      color: vm.batteryLow
                          ? OndaColors.warningDot
                          : OndaColors.sky,
                    ),
                    const SizedBox(width: 10),
                    RowValue('${vm.battery}%'),
                  ],
                ),
              ),
            )
          else
            row(
              ListRow(
                icon: OndaIcons.haptic,
                title: 'Haptic cues',
                subtitle: 'Set on the wearable',
                minHeight: 52,
                trailing: RowValue(
                  vm.hapticsOn ? 'On' : 'Off',
                  color: vm.hapticsOn
                      ? OndaColors.success
                      : OndaColors.textMuted,
                ),
              ),
            ),
          row(
            ListRow(
              icon: OndaIcons.database,
              title: 'Saved on your ONDA+',
              subtitle: 'Waiting to sync',
              minHeight: 52,
              trailing: RowValue(
                '${vm.savedOnDevice} ${vm.savedOnDevice == 1 ? 'moment' : 'moments'}',
              ),
            ),
          ),
          row(
            ListRow(
              icon: OndaIcons.clock,
              title: 'Last synced',
              minHeight: 52,
              trailing: RowValue(vm.lastSyncedLabel),
            ),
          ),
          const SizedBox(height: 8),
          if (c)
            SecondaryButton(
              label: 'Sync now',
              loading: vm.syncing,
              loadingLabel: 'Syncing…',
              onPressed: onSyncNow,
            )
          else
            PrimaryButton(
              label: 'Reconnect',
              loading: vm.reconnecting,
              loadingLabel: 'Reconnecting…',
              onPressed: onReconnect,
            ),
          const SizedBox(height: 4),
          OndaTextButton(label: 'Sync details', onPressed: onSyncDetails),
        ],
      ),
    );
  }
}
