import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';

/// Balanced, eye-friendly Apple HIG-inspired Light (Warm Paper) and
/// Dark (Midnight Slate) color tokens and themes.
class AppTheme {
  const AppTheme._();

  // Warm Paper (Light) - soft stone background, warm card, zero glare
  static const Color lightBackground = Color(0xFFF3F1EC);
  static const Color lightSurface = Color(0xFFFAF8F4);
  static const Color lightHairline = Color(0xFFE2DDD3);
  static const Color lightText = Color(0xFF1C1E24);
  static const Color lightSecondaryText = Color(0xFF6B7280);
  static const Color lightAccent = Color(0xFF007AFF);

  // Midnight Slate (Dark) - soft slate, zero harsh pure black
  static const Color darkBackground = Color(0xFF151921);
  static const Color darkSurface = Color(0xFF1E242E);
  static const Color darkHairline = Color(0xFF2D3544);
  static const Color darkText = Color(0xFFEAECEF);
  static const Color darkSecondaryText = Color(0xFF9BA3B0);
  static const Color darkAccent = Color(0xFF4DA3FF);

  // Balanced status accents
  static const Color statusDone = Color(0xFF2E9E5B);
  static const Color statusWaiting = Color(0xFFE08B1F);
  static const Color statusInProgress = Color(0xFF6360D8);
  static const Color statusCancelled = Color(0xFF8E95A2);

  static Color background(Brightness b) =>
      b == Brightness.dark ? darkBackground : lightBackground;

  static Color surface(Brightness b) =>
      b == Brightness.dark ? darkSurface : lightSurface;

  static Color hairline(Brightness b) =>
      b == Brightness.dark ? darkHairline : lightHairline;

  static Color primaryText(Brightness b) =>
      b == Brightness.dark ? darkText : lightText;

  static Color secondaryText(Brightness b) =>
      b == Brightness.dark ? darkSecondaryText : lightSecondaryText;

  static Color accent(Brightness b) =>
      b == Brightness.dark ? darkAccent : lightAccent;

  static Color statusColor(PlanStatus status, Brightness b) {
    switch (status) {
      case PlanStatus.todo:
        return accent(b);
      case PlanStatus.inProgress:
        return statusInProgress;
      case PlanStatus.waiting:
        return statusWaiting;
      case PlanStatus.done:
        return statusDone;
      case PlanStatus.cancelled:
        return statusCancelled;
    }
  }

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Vazirmatn',
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: lightAccent,
        secondary: statusInProgress,
        surface: lightSurface,
        onSurface: lightText,
        outlineVariant: lightHairline,
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: lightAccent,
        scaffoldBackgroundColor: lightBackground,
        barBackgroundColor: Color(0xCCF3F1EC),
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(fontFamily: 'Vazirmatn', color: lightText),
        ),
      ),
      dividerColor: lightHairline,
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: lightHairline, width: 0.6),
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Vazirmatn',
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: darkAccent,
        secondary: Color(0xFF817EF2),
        surface: darkSurface,
        onSurface: darkText,
        outlineVariant: darkHairline,
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: darkAccent,
        scaffoldBackgroundColor: darkBackground,
        barBackgroundColor: Color(0xCC151921),
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(fontFamily: 'Vazirmatn', color: darkText),
        ),
      ),
      dividerColor: darkHairline,
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: darkHairline, width: 0.6),
        ),
      ),
    );
  }
}
