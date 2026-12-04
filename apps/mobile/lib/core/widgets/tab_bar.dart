import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'onda_icon.dart';

/// The four pilot tabs (Insights and You are hidden for the pilot, §6.11).
enum OndaTab {
  home('Home', OndaIcons.tabHome),
  pause('Pause', OndaIcons.tabPause),
  device('Device', OndaIcons.tabDevice),
  privacy('Privacy', OndaIcons.tabPrivacy);

  const OndaTab(this.label, this.icon);
  final String label;
  final OndaIcons icon;
}

/// §9.4 TabBar — white, top 1 px border, 4 equal items: icon 22 (stroke 1.9)
/// + label 11.5; active primary / 700, inactive textMuted / 600. Height 84
/// including a 26 px bottom inset (or the device safe-area, if larger).
class OndaTabBar extends StatelessWidget {
  const OndaTabBar({super.key, required this.current, required this.onSelect});

  final OndaTab current;
  final ValueChanged<OndaTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final bottom = inset > 26 ? inset : 26.0;
    // v3 look: white bar with rounded top corners and a soft upward shadow.
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, bottom),
      decoration: const BoxDecoration(
        color: OndaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x141C6FA8),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Row(
        children: [for (final t in OndaTab.values) Expanded(child: _item(t))],
      ),
    );
  }

  Widget _item(OndaTab t) {
    final active = t == current;
    final color = active ? const Color(0xFF1FB0E0) : const Color(0xFF7C879B);
    return Semantics(
      button: true,
      selected: active,
      label: '${t.label} tab',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(t),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              OndaIcon(t.icon, size: 26, color: color),
              const SizedBox(height: 3),
              Text(
                t.label,
                maxLines: 1,
                style: (active ? OndaText.tabActive : OndaText.tab).copyWith(
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
