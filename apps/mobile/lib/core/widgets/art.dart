import 'package:flutter/widgets.dart';

/// Concept-art images cut out of the ONDA+ screenshots (v3 look). They are
/// stand-ins until ONDA+ supplies the original files: replace the PNGs in
/// `assets/images/` and nothing else changes.

/// The ONDA+ wristband product shot.
class WristbandImage extends StatelessWidget {
  const WristbandImage({super.key, this.width = 240});
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      'assets/images/band.png',
      width: width,
      height: width * 520 / 480,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    ),
  );
}

/// The ONDA+ robot mascot. [onBlue] uses the cut-out made for the blue
/// calm screens (it carries its own soft glow).
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.height = 120, this.onBlue = false});
  final double height;
  final bool onBlue;

  @override
  Widget build(BuildContext context) {
    final (file, ratio) = onBlue
        ? ('assets/images/mascot_blue.png', 320 / 300)
        : ('assets/images/mascot.png', 300 / 290);
    return ExcludeSemantics(
      child: Image.asset(
        file,
        height: height,
        width: height * ratio,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
