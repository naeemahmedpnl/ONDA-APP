import 'package:flutter/painting.dart';

/// ONDA+ type scale — CLAUDE.md §9.2. Plus Jakarta Sans, bundled as an asset.
///
/// Styles carry no colour so they inherit the surrounding [DefaultTextStyle]
/// (navy on light screens, white on deep blue). Use `copyWith(color: …)`.
abstract final class OndaText {
  static const family = 'PlusJakartaSans';
  static const monoFamily = 'JetBrainsMono';

  static const display = TextStyle(
    fontFamily: family,
    fontSize: 40,
    height: 46 / 40,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
  );
  static const heroCalm = TextStyle(
    fontFamily: family,
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
  );
  static const heroReady = TextStyle(
    fontFamily: family,
    fontSize: 36,
    height: 42 / 36,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
  );
  static const h1 = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
  );
  static const h2 = TextStyle(
    fontFamily: family,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );
  static const breathNumberIn = TextStyle(
    fontFamily: family,
    fontSize: 64,
    height: 72 / 64,
    fontWeight: FontWeight.w800,
    letterSpacing: -2,
  );
  static const breathNumberOut = TextStyle(
    fontFamily: family,
    fontSize: 56,
    height: 64 / 56,
    fontWeight: FontWeight.w800,
    letterSpacing: -2,
  );
  static const stat = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  );
  static const tileStat = TextStyle(
    fontFamily: family,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  );
  static const title = TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
  static const rowTitle = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const bodySmall = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const micro = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const overline = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
  );
  static const tab = TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    height: 16 / 11.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const tabActive = TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    height: 16 / 11.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );

  /// Sync log lines — JetBrains Mono 11.5/20 (§10.14).
  static const log = TextStyle(
    fontFamily: monoFamily,
    fontSize: 11.5,
    height: 20 / 11.5,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
}
