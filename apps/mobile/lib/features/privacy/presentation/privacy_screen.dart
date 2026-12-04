import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'privacy_dialogs.dart';

/// 33 Privacy and data (`/privacy`) — §10.17, ref 33. Rendered inside the
/// tab shell.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({
    super.key,
    required this.researchConsent,
    required this.onResearchChanged,
    required this.onDownload,
    required this.onDeleteConfirmed,
    required this.onOpenHistory,
    required this.onOpenNotice,
    this.downloading = false,
  });

  final bool researchConsent;

  /// Called with the new value only after the user confirms in the research
  /// sheet → `POST /me/consents {purpose:"research"}`.
  final ValueChanged<bool> onResearchChanged;

  /// "Download my data" → GET /me/export → share sheet.
  final VoidCallback onDownload;

  /// Called after "Delete account" is confirmed in the dialog.
  final VoidCallback onDeleteConfirmed;

  /// "Retention and consent history".
  final VoidCallback onOpenHistory;

  /// "Read the Privacy Notice".
  final VoidCallback onOpenNotice;
  final bool downloading;

  Future<void> _toggleResearch(BuildContext context, bool v) async {
    final ok = await showResearchConfirmSheet(context, turningOn: v);
    if (ok == true) onResearchChanged(v);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDeleteAccountDialog(context);
    if (ok == true) onDeleteConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    Widget dataRow(OndaIcons icon, String title, VoidCallback? onTap) =>
        ListRow(
          icon: icon,
          title: title,
          titleStyle: _rowTitle,
          minHeight: 52,
          chevron: true,
          onTap: onTap,
        );
    return OndaPage(
      inTabShell: true,
      top: 8,
      bottom: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OndaHeader(logoWidth: 168),
          const SizedBox(height: 10),
          const OndaTitle(
            'Privacy and data',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 12),
          OndaCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(
                    child: _Tile(icon: OndaIcons.lock, label: 'Encrypted'),
                  ),
                  Container(width: 1, color: OndaColors.divider),
                  const Expanded(
                    child: _Tile(icon: OndaIcons.pin, label: 'Stored in the UK'),
                  ),
                  Container(width: 1, color: OndaColors.divider),
                  const Expanded(
                    child: _Tile(
                      icon: OndaIcons.idCard,
                      label: 'Pseudonymised',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          OndaCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconTile(
                  size: 42,
                  child: OndaIcon(
                    OndaIcons.sliders,
                    size: 24,
                    color: OndaColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: SwitchRow(
                    title: 'Research use',
                    subtitle: 'Share pseudonymised data with the research team. Optional, and separate from using the app.',
                    value: researchConsent,
                    onChanged: (v) => _toggleResearch(context, v),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    titleStyle: OndaText.title.copyWith(
                      fontSize: 18,
                      color: OndaColors.navy,
                    ),
                    subtitleStyle: OndaText.caption.copyWith(
                      fontSize: 14,
                      height: 1.4,
                      color: OndaColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OndaCard(
            padding: const EdgeInsets.only(top: 14, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const IconTile(
                        size: 40,
                        child: Icon(
                          Icons.download_rounded,
                          size: 22,
                          color: OndaColors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Semantics(
                        header: true,
                        child: Text(
                          'Your data',
                          style: OndaText.title.copyWith(
                            fontSize: 18,
                            color: OndaColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                dataRow(
                  OndaIcons.document,
                  downloading ? 'Preparing your data…' : 'Download my data',
                  downloading ? null : onDownload,
                ),
                const OndaDivider(indent: 72),
                dataRow(
                  OndaIcons.trash,
                  'Delete my account',
                  () => _delete(context),
                ),
                const OndaDivider(indent: 72),
                dataRow(
                  OndaIcons.clock,
                  'Retention and consent history',
                  onOpenHistory,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MistCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: MergeSemantics(
              child: Row(
                children: [
                  const IconTile(
                    size: 46,
                    color: OndaColors.white,
                    child: OndaIcon(
                      OndaIcons.building,
                      size: 22,
                      color: OndaColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your employer has no access to your individual data.',
                      style: OndaText.bodySmall.copyWith(
                        color: OndaColors.textBody,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          OndaTextButton(
            label: 'Read the Privacy Notice',
            onPressed: onOpenNotice,
            fontSize: 15,
          ),
        ],
      ),
    );
  }

  static const _rowTitle = TextStyle(
    fontFamily: OndaText.family,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    color: OndaColors.navy,
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label});
  static const _style = TextStyle(
    fontFamily: OndaText.family,
    fontSize: 12.5,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    color: OndaColors.navy,
  );
  final OndaIcons icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      children: [
        IconTile(
          size: 42,
          color: const Color(0xFFF1F5F9),
          child: OndaIcon(icon, size: 20, color: OndaColors.navy),
        ),
        const SizedBox(height: 8),
        // A single long word ("Pseudonymised") shrinks to fit instead of
        // breaking mid-word; multi-word labels wrap.
        if (label.contains(' '))
          Text(label, style: _style, textAlign: TextAlign.center)
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: _style, maxLines: 1),
          ),
      ],
    ),
  );
}
