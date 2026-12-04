import 'package:flutter/painting.dart';

/// ONDA+ colour tokens.
///
/// v3 look: retuned to the ONDA+ concept screenshots kept in
/// `design-reference/v3-screens/` (cyan accent, soft light-blue paper, bright
/// ocean-blue calm screens, navy for the moment screen). Token *names* still
/// follow CLAUDE.md §9.1 so every widget picks the new values up.
///
/// A few extra one-off colours that appear in §9.4 / §10 (disabled button,
/// input border, segmented track, spinner track, wearable pod inner, log
/// colours) live at the bottom so nothing is hard-coded inside widgets.
abstract final class OndaColors {
  // §9.1
  static const navy = Color(0xFF0B1A3C);
  static const deepBlue = Color(0xFF0B6FB8); // ocean blue (calm screens)
  static const deepBlueRaised = Color(0x26FFFFFF); // frosted tile on blue
  static const deepLine = Color(0x59FFFFFF); // hairline on blue
  static const onDeepBody = Color(0xFFDDF3FC);
  static const onDeepMuted = Color(0xFFBFE6F8);
  static const primary = Color(0xFF169FD0); // ONDA cyan
  static const primaryPressed = Color(0xFF0E84B0);
  static const sky = Color(0xFF2EC3EE);
  static const skyLight = Color(0xFF7FDDF8);
  static const paper = Color(0xFFF5FAFE);
  static const surface = Color(0xFFFFFFFF);
  static const mist = Color(0xFFE5F5FC);
  static const border = Color(0xFFE3EEF6);
  static const divider = Color(0xFFEAF2F8);
  static const borderStrong = Color(0xFFBCE3F4);
  static const textMuted = Color(0xFF5E6B82);
  static const textBody = Color(0xFF3F5068);
  static const chevron = Color(0xFF55627A);
  static const track = Color(0xFFE9F1F7);
  static const success = Color(0xFF136B47);
  static const successBg = Color(0xFFE4F4EC);
  static const successDot = Color(0xFF22B86A);
  static const warning = Color(0xFF8A4B08);
  static const warningBg = Color(0xFFFCF1DE);
  static const warningDot = Color(0xFFC77A12);
  static const worse = Color(0xFFA4421A);
  static const worseBg = Color(0xFFFCEDE6);
  static const logBg = Color(0xFF0F1B2D);

  // One-off values named in §9.4 / §10.
  static const white = Color(0xFFFFFFFF);
  static const primaryDisabled = Color(
    0xFFA9DCEF,
  ); // §9.4 PrimaryButton disabled
  static const inputBorder = Color(
    0xFFD5DFEC,
  ); // §10.2 field, §10.16 Skip border
  static const segmentTrack = Color(0xFFFFFFFF); // §9.4 SegmentedControl
  static const spinnerTrack = Color(0xFFD5E1F2); // ref 07 spinner
  static const footerDivider = Color(0xFFE8EDF4); // ref 06 footer, ref 10 rows
  static const podInner = Color(0xFF13284A); // §9.4 WearableIllustration

  // Sync log (§10.14).
  static const logSent = Color(0xFF8FB0F5);
  static const logReceived = Color(0xFFDCE5FB);
  static const logOk = Color(0xFF7FD1A8);
  static const logWarning = Color(0xFFF2C46B);
  static const logTime = Color(0xFF8C9BB3);
}

/// v3 look: gradients, glows and backdrops from the concept screenshots.
abstract final class OndaLook {
  // Light screens: near-white paper fading to a pale sky tint.
  static const paperTop = Color(0xFFF8FBFE);
  static const paperBottom = Color(0xFFEDF6FC);
  static const wave = Color(0xFFD9F0FB);
  static const waveDeep = Color(0xFFC9E9F8);

  // Calm screens (14, 15/16, 17): bright ocean-blue gradient.
  static const oceanTop = Color(0xFF0A5DA7);
  static const oceanMid = Color(0xFF1792DA);
  static const oceanBottom = Color(0xFF1A8BD3);
  static const oceanWave = Color(0x3389D6F5);

  // Moment screen (38): deep night navy with fine wave lines.
  static const nightTop = Color(0xFF061E41);
  static const nightBottom = Color(0xFF0A2A57);
  static const nightLine = Color(0x334E8FD0);

  // Primary pill button: cyan gradient with a soft cyan glow.
  static const buttonTop = Color(0xFF3FC8EB);
  static const buttonBottom = Color(0xFF1597C5);
  static const buttonGlow = Color(0x4D22B0E0);

  // Cards: frosted white with a cool hairline and a faint shadow.
  static const cardFill = Color(0xEBFFFFFF);
  static const cardShadow = Color(0x0F1C6FA8);
  static const tileFill = Color(0xFFE3F4FB);

  // Text on calm-blue screens: a light link blue (e.g. "Not now").
  static const onOceanLink = Color(0xFFBFEAFB);
  static const onButtonWhite = Color(0xFF1B6FC2); // text on white pill
}

/// Radii — §9.3.
abstract final class OndaRadii {
  static const button = 999.0; // v3: full pill
  static const card = 20.0;
  static const tile = 14.0;
  static const iconTileSmall = 10.0; // 36 px tiles
  static const iconTileLarge = 12.0; // 40–44 px tiles
  static const back = 14.0;
  static const chip = 999.0;
}

/// Spacing — §9.3.
abstract final class OndaSpace {
  static const gutter = 24.0;
}
