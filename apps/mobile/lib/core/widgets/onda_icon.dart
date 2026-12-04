import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Stroke icons copied from `design-reference/` into `assets/icons/`.
enum OndaIcons {
  chevronLeft('chevron_left'),
  chevronRight('chevron_right'),
  document('document'),
  sliders('sliders'),
  trash('trash'),
  building('building'),
  buildingSimple('building_simple'),
  bluetooth('bluetooth'),
  phone('phone'),
  phoneOff('phone_off'),
  battery('battery'),
  pulse('pulse'),
  device('device'),
  check('check'),
  checkBold('check_bold'),
  checkChip('check_chip'),
  info('info'),
  haptic('haptic'),
  database('database'),
  clock('clock'),
  sync('sync'),
  lock('lock'),
  pin('pin'),
  idCard('id_card'),
  arrowUp('arrow_up'),
  dash('dash'),
  arrowDown('arrow_down'),
  warning('warning'),
  tabHome('tab_home'),
  tabPause('tab_pause'),
  tabDevice('tab_device'),
  tabPrivacy('tab_privacy');

  const OndaIcons(this.file);
  final String file;
  String get asset => 'assets/icons/$file.svg';
}

/// Renders a monochrome stroke icon tinted to [color]. Decorative by default
/// (excluded from semantics) — the surrounding control carries the label.
class OndaIcon extends StatelessWidget {
  const OndaIcon(this.icon, {super.key, this.size = 20, required this.color});

  final OndaIcons icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      icon.asset,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
