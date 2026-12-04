import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'onda_icon.dart';

/// §9.4 BackButton44 — 44×44 touch target with a bare chevron (v3 look):
/// navy on light screens, white [onDeep].
class BackButton44 extends StatelessWidget {
  const BackButton44({super.key, required this.onPressed, this.onDeep = false});

  final VoidCallback? onPressed;
  final bool onDeep;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        // v3 look: a bare chevron, no box (concept screenshots).
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.centerLeft,
          child: OndaIcon(
            OndaIcons.chevronLeft,
            size: 26,
            color: onDeep ? OndaColors.white : OndaColors.navy,
          ),
        ),
      ),
    );
  }
}
