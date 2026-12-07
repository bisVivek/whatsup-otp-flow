import 'package:flutter/cupertino.dart';

/// Design tokens. Every size in the app comes from here.
///
/// Erizo green on soft grey-green neutrals, after the waged.io look:
/// Plus Jakarta Sans for reading text and controls, Bricolage Grotesque for
/// headings and figures, pill buttons. Light and dark follow the device.
abstract final class AppSpace {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;

  /// Horizontal page edge, matches iOS inset grouped lists.
  static const double page = 20;

  /// Side margin of the sign in screens.
  static const double auth = 28;
}

abstract final class AppRadius {
  static const double control = 12;
  static const double input = 10;
  static const double card = 16;
  static const double small = 6;
  static const double pill = 999;
}

abstract final class AppMotion {
  static const Curve curve = Cubic(0.22, 1, 0.36, 1);
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration enter = Duration(milliseconds: 400);
  static const Duration slow = Duration(milliseconds: 900);
}

/// The brand greens of the splash and the sign in header. Fixed: the same
/// in light and dark mode.
abstract final class BrandColors {
  static const green = Color(0xFF108A00);
  static const deep = Color(0xFF0A5C00);
  static const deepest = Color(0xFF063B00);
  static const mint = Color(0xFFBDF0B0);
  static const white = Color(0xFFFFFFFF);
}

abstract final class AppColors {
  static const page = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF5F6F5),
    darkColor: Color(0xFF0E110E),
  );
  static const card = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF1B201B),
  );
  static const raised = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF2F3F2),
    darkColor: Color(0xFF232823),
  );
  static const textPrimary = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF141A15),
    darkColor: Color(0xFFEDF0ED),
  );
  static const textSecondary = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF5E6560),
    darkColor: Color(0xFF9CA39D),
  );
  static const textMuted = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF6E756F),
    darkColor: Color(0xFF8A918B),
  );

  /// Rows and section dividers.
  static const hairline = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE2E5E2),
    darkColor: Color(0xFF2A302A),
  );

  /// The darker outline of text fields.
  static const field = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFC6CBC6),
    darkColor: Color(0xFF3D453D),
  );

  /// The brand green: main buttons, links, focus and progress.
  static const accent = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF108A00),
    darkColor: Color(0xFF14A800),
  );

  /// Green text, lifted in dark mode to stay readable.
  static const accentInk = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF108A00),
    darkColor: Color(0xFF6BD167),
  );

  /// Pale green behind selected or highlighted things.
  static const tint = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE8F5E4),
    darkColor: Color(0xFF1A3517),
  );

  /// Text set on top of an accent fill.
  static const onAccent = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFFFFFFFF),
  );

  static const positive = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF11734A),
    darkColor: Color(0xFF5BD39A),
  );
  static const negative = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFB42318),
    darkColor: Color(0xFFFF8073),
  );
}

/// Reading text and controls.
const kFontFamily = 'PlusJakartaSans';

/// Headings and figures.
const kDisplayFamily = 'BricolageGrotesque';

/// The latin subset of Plus Jakarta Sans lacks ₹; the latin-ext one has it.
const _fallback = ['PlusJakartaSansExt'];
const _displayFallback = [kFontFamily, 'PlusJakartaSansExt'];

abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  /// Big page heading, e.g. "Sign in".
  static const largeTitle = TextStyle(
    fontFamily: kDisplayFamily,
    fontFamilyFallback: _displayFallback,
    fontSize: 30,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
  );
  static const title = TextStyle(
    fontFamily: kDisplayFamily,
    fontFamilyFallback: _displayFallback,
    fontSize: 21,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );
  static const body = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: _fallback,
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const bodyStrong = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: _fallback,
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
  static const callout = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: _fallback,
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  /// Field labels.
  static const label = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: _fallback,
    fontSize: 13.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  static const footnote = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: _fallback,
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );
  static const figure = TextStyle(
    fontFamily: kDisplayFamily,
    fontFamilyFallback: _displayFallback,
    fontSize: 28,
    height: 1,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const heroFigure = TextStyle(
    fontFamily: kDisplayFamily,
    fontFamilyFallback: _displayFallback,
    fontSize: 64,
    height: 1,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.6,
    fontFeatures: _tabular,
  );
  static const otpDigit = TextStyle(
    fontFamily: kDisplayFamily,
    fontFamilyFallback: _displayFallback,
    fontSize: 22,
    height: 1,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const tabular = _tabular;
}

CupertinoThemeData buildAppTheme() {
  return const CupertinoThemeData(
    primaryColor: AppColors.accent,
    primaryContrastingColor: AppColors.onAccent,
    scaffoldBackgroundColor: AppColors.page,
    barBackgroundColor: CupertinoDynamicColor.withBrightness(
      color: Color(0xF0F5F6F5),
      darkColor: Color(0xF00E110E),
    ),
    textTheme: CupertinoTextThemeData(
      primaryColor: AppColors.accent,
      textStyle: TextStyle(
        fontFamily: kFontFamily,
        fontFamilyFallback: _fallback,
        fontSize: 16,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

extension AppColorX on BuildContext {
  Color c(CupertinoDynamicColor color) => color.resolveFrom(this);
}
