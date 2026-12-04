import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Platform switch with the active colour set to `primary` (§9.4 Switch).
class OndaSwitch extends StatelessWidget {
  const OndaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: const Color(0xFF2EC0EC),
        activeThumbColor: OndaColors.white,
      ),
    );
  }
}

/// A row with title / subtitle and a trailing [OndaSwitch]. The whole row is
/// tappable and exposed to screen readers as one toggle.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.minHeight = 60,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.titleStyle,
    this.subtitleStyle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style:
                            titleStyle ??
                            OndaText.rowTitle.copyWith(color: OndaColors.navy),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style:
                              subtitleStyle ??
                              OndaText.caption.copyWith(
                                color: OndaColors.textMuted,
                              ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                OndaSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
