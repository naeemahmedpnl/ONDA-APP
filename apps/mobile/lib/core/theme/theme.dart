import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';
import 'typography.dart';

/// Builds the single light [ThemeData] for the app. Deep-blue screens set
/// their own background and text colour locally (§9.1).
ThemeData buildOndaTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: OndaText.family,
    scaffoldBackgroundColor: OndaColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: OndaColors.primary,
      primary: OndaColors.primary,
      surface: OndaColors.surface,
      error: OndaColors.worse,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: OndaText.family,
      bodyColor: OndaColors.navy,
      displayColor: OndaColors.navy,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: OndaColors.primary,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(OndaColors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? OndaColors.primary
            : OndaColors.track,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dividerColor: OndaColors.divider,
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: OndaColors.primary,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: OndaColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: OndaColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
}

/// Status bar styles: light icons on deep blue, dark icons elsewhere.
abstract final class OndaStatusBar {
  static const onDeep = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS: dark background → light text
  );
  static const onLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );
}
