/// Design tokens: every colour, spacing, radius and duration in one place.
///
/// Palette: Nile Rose — rose-plum primary on blush cream, restrained copper
/// accent, five pastel subject families, full plum-charcoal dark mode.
library;

import 'package:flutter/material.dart';

class AppColors {
  /// Rose-plum — the single primary action colour.
  static const Color primaryLight = Color(0xFF8E3B52);
  static const Color primaryDark = Color(0xFFD98CA6);

  /// Copper accent, used sparingly (price emphasis, cover details).
  static const Color accent = Color(0xFF985A3B);
  static const Color tertiaryLight = Color(0xFF356C54);
  static const Color tertiaryDark = Color(0xFFC4E0CB);

  static const Color success = Color(0xFF2F7D5B);
  static const Color warning = Color(0xFF8A6400);
  static const Color error = Color(0xFFB3403A);
  static const Color info = Color(0xFF2F5D78);

  static const Color successDark = Color(0xFF8FD3B0);
  static const Color warningDark = Color(0xFFF0C86A);
  static const Color errorDark = Color(0xFFF08A8A);
  static const Color infoDark = Color(0xFFC4DCEA);

  /// Blush cream background.
  static const Color surfaceLight = Color(0xFFFBF5F2);
  static const Color surfaceDark = Color(0xFF1E1720);

  /// Mid surface between background and card.
  static const Color surfaceContainerLight = Color(0xFFF6ECE8);
  static const Color surfaceContainerDark = Color(0xFF241B28);

  /// Raised card surface.
  static const Color surfaceLowLight = Color(0xFFFFFBF9);
  static const Color surfaceHighLight = Color(0xFFF1E3E0);
  static const Color surfaceLowDark = Color(0xFF2A2130);
  static const Color surfaceHighDark = Color(0xFF332839);

  static const Color onSurfaceLight = Color(0xFF3A2430);
  /// 6.6:1 on the blush cream surface: secondary text stays readable at
  /// caption size instead of fading into the background.
  static const Color onSurfaceVariantLight = Color(0xFF6B515B);
  static const Color onSurfaceDark = Color(0xFFF2E9EE);
  static const Color onSurfaceVariantDark = Color(0xFFB9A8B3);

  static const Color outlineLight = Color(0xFFC9AEB4);
  static const Color outlineDark = Color(0xFF6E5A66);

  static const Color borderLight = Color(0xFFEBDCD9);
  static const Color borderDark = Color(0xFF4A3B47);

  /// Quiet success surface (sage).
  static const Color sageLight = Color(0xFFE4EFE6);
  static const Color sageDark = Color(0xFF2E3B33);

  /// Clay tint behind copper accents.
  static const Color clayLight = Color(0xFFF4E3D7);
  static const Color clayDark = Color(0xFF402E22);
}

/// One pastel family per subject: a soft cover background with a readable ink.
/// Pairs are fixed constants, never derived from a per-process hash, so a
/// subject keeps its family across runs and themes.
class SubjectTint {
  const SubjectTint({
    required this.backgroundLight,
    required this.inkLight,
    required this.backgroundDark,
    required this.inkDark,
  });

  final Color backgroundLight;
  final Color inkLight;
  final Color backgroundDark;
  final Color inkDark;

  Color background(Brightness brightness) =>
      brightness == Brightness.dark ? backgroundDark : backgroundLight;

  Color ink(Brightness brightness) =>
      brightness == Brightness.dark ? inkDark : inkLight;

  static const SubjectTint rose = SubjectTint(
    backgroundLight: Color(0xFFF7E1E7),
    inkLight: Color(0xFF8E3B52),
    backgroundDark: Color(0xFF4A2C38),
    inkDark: Color(0xFFF2C9D6),
  );
  static const SubjectTint lavender = SubjectTint(
    backgroundLight: Color(0xFFE9E4F6),
    inkLight: Color(0xFF5C4B8A),
    backgroundDark: Color(0xFF3A3350),
    inkDark: Color(0xFFD6CCF0),
  );
  static const SubjectTint sage = SubjectTint(
    backgroundLight: Color(0xFFE4EFE6),
    inkLight: Color(0xFF356C54),
    backgroundDark: Color(0xFF2E3B33),
    inkDark: Color(0xFFC4E0CB),
  );
  static const SubjectTint honey = SubjectTint(
    backgroundLight: Color(0xFFF7EBD9),
    inkLight: Color(0xFF8A5A20),
    backgroundDark: Color(0xFF453A28),
    inkDark: Color(0xFFEFD9AE),
  );
  static const SubjectTint sky = SubjectTint(
    backgroundLight: Color(0xFFE1EDF4),
    inkLight: Color(0xFF2F5D78),
    backgroundDark: Color(0xFF2C3A44),
    inkDark: Color(0xFFC4DCEA),
  );

  static const List<SubjectTint> all = <SubjectTint>[
    rose,
    lavender,
    sage,
    honey,
    sky,
  ];
}

/// Manuscript glass palette for the home tab: warm paper, maroon ink and
/// gold-leaf accents. Every other screen keeps the Nile Rose tokens above.
class ManuscriptColors {
  const ManuscriptColors({
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.inkFaint,
    required this.homeRule,
    required this.paperRaised,
    required this.selectedTint,
    required this.gold,
    required this.goldDeep,
    required this.goldLight,
    required this.goldInk,
    required this.resumeBg,
    required this.resumePattern,
    required this.resumeTrack,
    required this.resumeMuted,
    required this.resumeOnGold,
    required this.resumeShadow,
    required this.cream,
  });

  final Color ink;
  final Color inkSoft;
  final Color inkMuted;
  final Color inkFaint;
  final Color homeRule;
  final Color paperRaised;
  final Color selectedTint;
  final Color gold;
  final Color goldDeep;
  final Color goldLight;
  final Color goldInk;
  final Color resumeBg;
  final Color resumePattern;
  final Color resumeTrack;
  final Color resumeMuted;
  final Color resumeOnGold;
  final Color resumeShadow;
  final Color cream;

  static const ManuscriptColors light = ManuscriptColors(
    ink: Color(0xFF2E1A24),
    inkSoft: Color(0xFF4A3440),
    inkMuted: Color(0xFF6B515B),
    inkFaint: Color(0xFFB59AA3),
    homeRule: Color(0xFFEADBD6),
    paperRaised: Color(0xFFFFFCFA),
    selectedTint: Color(0xFFF7E1E7),
    gold: Color(0xFFD9B26A),
    goldDeep: Color(0xFFC79A4B),
    goldLight: Color(0xFFF3D9A0),
    goldInk: Color(0xFF7A4E14),
    resumeBg: Color(0xFF6B2338),
    resumePattern: Color(0xFF7F3249),
    resumeTrack: Color(0xFF87405A),
    resumeMuted: Color(0xFFE3C3CD),
    resumeOnGold: Color(0xFF4A1626),
    resumeShadow: Color(0x996B2338),
    cream: Color(0xFFF6E9D7),
  );

  static const ManuscriptColors dark = ManuscriptColors(
    ink: Color(0xFFF2E9EE),
    inkSoft: Color(0xFFD9C9D1),
    inkMuted: Color(0xFFB9A8B3),
    inkFaint: Color(0xFF6E5A66),
    homeRule: Color(0xFF3A2D36),
    paperRaised: Color(0xFF2A2130),
    selectedTint: Color(0xFF4A2C38),
    gold: Color(0xFFD9B26A),
    goldDeep: Color(0xFFE0BC78),
    goldLight: Color(0xFFF3D9A0),
    goldInk: Color(0xFFEFD9AE),
    resumeBg: Color(0xFF4A1A2A),
    resumePattern: Color(0xFF5C2638),
    resumeTrack: Color(0xFF6A2E44),
    resumeMuted: Color(0xFFD9B5C2),
    resumeOnGold: Color(0xFF4A1626),
    resumeShadow: Color(0x99000000),
    cream: Color(0xFFF6E9D7),
  );

  static ManuscriptColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// The five dark book covers. A subject keeps its family across home and the
/// subjects hub because the mapping is fixed to [SubjectTint].
class BookPalette {
  const BookPalette({required this.background, required this.muted});

  final Color background;
  final Color muted;

  static const BookPalette maroon = BookPalette(
    background: Color(0xFF6B2338),
    muted: Color(0xFFE3C3CD),
  );

  // Teal and ochre are darker than the brief's swatches so cream text holds
  // 7:1 on every cover.
  static const BookPalette teal = BookPalette(
    background: Color(0xFF1B524D),
    muted: Color(0xFFBFDCD6),
  );
  static const BookPalette indigo = BookPalette(
    background: Color(0xFF2B3F6B),
    muted: Color(0xFFC6D0E6),
  );
  static const BookPalette ochre = BookPalette(
    background: Color(0xFF6B4212),
    muted: Color(0xFFF1DDBE),
  );
  static const BookPalette plum = BookPalette(
    background: Color(0xFF4E2F5E),
    muted: Color(0xFFD8C6E2),
  );

  /// Same order as [SubjectTint.all]: rose→maroon, lavender→plum, sage→teal,
  /// honey→ochre, sky→indigo.
  static BookPalette forTint(SubjectTint tint) {
    if (identical(tint, SubjectTint.rose)) return maroon;
    if (identical(tint, SubjectTint.lavender)) return plum;
    if (identical(tint, SubjectTint.sage)) return teal;
    if (identical(tint, SubjectTint.honey)) return ochre;
    return indigo;
  }
}

class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Normal phone gutter. 320dp screens use [gutterOf] for 16.
  static const double screen = 20;
  static const double screenNarrow = 16;
  static const double minTapTarget = 48;

  static double gutterOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= 320 ? screenNarrow : screen;

  static EdgeInsetsGeometry pageGutter(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: gutterOf(context));
}

class AppRadii {
  static const double input = 14;
  static const double button = 14;
  static const double card = 22;
  static const double sheet = 28;
  static const double pill = 999;

  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius inputAll = BorderRadius.all(Radius.circular(input));
  static const BorderRadius buttonAll = BorderRadius.all(
    Radius.circular(button),
  );
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
}

class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Curve curve = Curves.easeOutCubic;

  /// Celebration motion: real events only, never blocking input.
  static const Duration checkDraw = Duration(milliseconds: 280);
  static const Duration ringPulse = Duration(milliseconds: 500);
  static const Duration feedbackRise = Duration(milliseconds: 240);
  static const Duration countUp = Duration(milliseconds: 600);
  static const Duration sparkle = Duration(milliseconds: 750);
  static const Duration bannerPop = Duration(milliseconds: 500);
}

class AppType {
  static const String readingFamily = 'Naskh';
  static const String uiFamily = 'PlexArabic';

  /// Arabic reading text needs generous leading so diacritics are never clipped.
  static const double readingLineHeight = 1.8;
  static const double readingSize = 22;

  /// Latin prose keeps its own comfortable rhythm inside the same reader.
  static const double latinReadingLineHeight = 1.65;
  static const double latinReadingSize = 17;

  /// Long passages may use the compact reading size, never smaller.
  static const double readingSizeLong = 20;
  static const double bodySize = 16;
  static const double secondarySize = 13;
  static const double navLabelSize = 12.5;
}
