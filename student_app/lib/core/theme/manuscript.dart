/// The "Manuscript Library" design system: warm paper, maroon ink, gold-leaf
/// accents and Naskh typography. Registered as a [ThemeExtension] so the rest of
/// the app keeps its existing Material colours untouched.
library;

import 'package:flutter/material.dart';

import 'tokens.dart';

@immutable
class ManuscriptTheme extends ThemeExtension<ManuscriptTheme> {
  const ManuscriptTheme({
    required this.naskh,
    required this.paper,
    required this.paperRaised,
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.inkFaint,
    required this.rule,
    required this.leader,
    required this.selected,
    required this.maroon,
    required this.maroonPattern,
    required this.maroonMuted,
    required this.accentInk,
    required this.gold,
    required this.goldDeep,
    required this.goldInk,
    required this.shelf,
    required this.cream,
    required this.success,
    required this.danger,
    required this.reviewBorder,
    required this.screenTitle,
    required this.displayTitle,
    required this.sectionTitle,
    required this.bookTitle,
    required this.itemTitle,
    required this.yearNumeral,
    required this.tocNumeral,
    required this.meta,
    required this.label,
  });

  /// True when display roles are set in Naskh. Latin reads in the UI font.
  final bool naskh;

  final Color paper;
  final Color paperRaised;
  final Color ink;
  final Color inkSoft;
  final Color inkMuted;
  final Color inkFaint;
  final Color rule;
  final Color leader;
  final Color selected;
  final Color maroon;
  final Color maroonPattern;
  final Color maroonMuted;
  final Color accentInk;
  final Color gold;
  final Color goldDeep;
  final Color goldInk;
  final Color shelf;
  final Color cream;
  final Color success;
  final Color danger;

  /// Hairline of the review ribbon on the subjects shelf.
  final Color reviewBorder;

  final TextStyle screenTitle;
  final TextStyle displayTitle;
  final TextStyle sectionTitle;
  final TextStyle bookTitle;
  final TextStyle itemTitle;
  final TextStyle yearNumeral;
  final TextStyle tocNumeral;
  final TextStyle meta;
  final TextStyle label;

  static ManuscriptTheme light({bool naskh = true}) =>
      _build(Brightness.light, naskh);

  static ManuscriptTheme dark({bool naskh = true}) =>
      _build(Brightness.dark, naskh);

  static ManuscriptTheme _build(Brightness brightness, bool naskh) {
    final bool isDark = brightness == Brightness.dark;
    final Color ink = isDark ? const Color(0xFFF2E9EE) : const Color(0xFF2E1A24);
    final Color inkSoft = isDark
        ? const Color(0xFFD9C9D1)
        : const Color(0xFF4A3440);
    final Color inkMuted = isDark
        ? const Color(0xFFB9A8B3)
        : const Color(0xFF6B515B);
    const Color gold = Color(0xFFD9B26A);
    final Color goldDeep = isDark
        ? const Color(0xFFE0BC78)
        : const Color(0xFFC79A4B);
    final Color goldInk = isDark
        ? const Color(0xFFEFD9AE)
        : const Color(0xFF7A4E14);
    const Color cream = Color(0xFFF6E9D7);
    return ManuscriptTheme(
      naskh: naskh,
      paper: isDark ? const Color(0xFF1E1720) : const Color(0xFFFBF5F2),
      paperRaised: isDark ? const Color(0xFF2A2130) : const Color(0xFFFFFCFA),
      ink: ink,
      inkSoft: inkSoft,
      inkMuted: inkMuted,
      inkFaint: isDark ? const Color(0xFF6E5A66) : const Color(0xFFB59AA3),
      rule: isDark ? const Color(0xFF3A2D36) : const Color(0xFFEADBD6),
      leader: isDark ? const Color(0xFF5A4652) : const Color(0xFFCDB7B0),
      selected: isDark ? const Color(0xFF4A2C38) : const Color(0xFFF7E1E7),
      maroon: isDark ? const Color(0xFF4A1A2A) : const Color(0xFF6B2338),
      maroonPattern: isDark
          ? const Color(0xFF5C2638)
          : const Color(0xFF7F3249),
      maroonMuted: isDark
          ? const Color(0xFFD9B5C2)
          : const Color(0xFFE3C3CD),
      accentInk: isDark ? const Color(0xFFE3A3B8) : const Color(0xFF8E3B52),
      gold: gold,
      goldDeep: goldDeep,
      goldInk: goldInk,
      shelf: isDark ? const Color(0xFF3A2C33) : const Color(0xFFE3D0C6),
      cream: cream,
      success: isDark ? AppColors.successDark : AppColors.success,
      danger: isDark ? AppColors.errorDark : AppColors.error,
      reviewBorder: isDark ? const Color(0xFF5C4A2A) : const Color(0xFFE3C892),
      screenTitle: _reading(naskh, 20, ink, height: 1.5),
      displayTitle: _reading(naskh, 24, ink, height: 1.5),
      sectionTitle: _reading(naskh, 16.5, ink, height: 1.4),
      bookTitle: _reading(naskh, 17, cream, height: 1.35),
      itemTitle: _reading(naskh, 15, ink, height: 1.4),
      yearNumeral: _reading(naskh, 24, gold, height: 1.3),
      tocNumeral: _reading(naskh, 20, goldDeep, height: 1.2),
      meta: _reading(
        false,
        11,
        inkMuted,
        weight: FontWeight.w400,
        height: 1.4,
      ),
      label: _reading(
        false,
        13,
        inkSoft,
        weight: FontWeight.w500,
        height: 1.4,
      ),
    );
  }

  static TextStyle _reading(
    bool naskh,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w700,
    double? height,
  }) => TextStyle(
    fontFamily: naskh ? AppType.readingFamily : AppType.uiFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
    letterSpacing: 0,
  );

  @override
  ManuscriptTheme copyWith({
    bool? naskh,
    Color? paper,
    Color? paperRaised,
    Color? ink,
    Color? inkSoft,
    Color? inkMuted,
    Color? inkFaint,
    Color? rule,
    Color? leader,
    Color? selected,
    Color? maroon,
    Color? maroonPattern,
    Color? maroonMuted,
    Color? accentInk,
    Color? gold,
    Color? goldDeep,
    Color? goldInk,
    Color? shelf,
    Color? cream,
    Color? success,
    Color? danger,
    Color? reviewBorder,
    TextStyle? screenTitle,
    TextStyle? displayTitle,
    TextStyle? sectionTitle,
    TextStyle? bookTitle,
    TextStyle? itemTitle,
    TextStyle? yearNumeral,
    TextStyle? tocNumeral,
    TextStyle? meta,
    TextStyle? label,
  }) => ManuscriptTheme(
    naskh: naskh ?? this.naskh,
    paper: paper ?? this.paper,
    paperRaised: paperRaised ?? this.paperRaised,
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
    inkMuted: inkMuted ?? this.inkMuted,
    inkFaint: inkFaint ?? this.inkFaint,
    rule: rule ?? this.rule,
    leader: leader ?? this.leader,
    selected: selected ?? this.selected,
    maroon: maroon ?? this.maroon,
    maroonPattern: maroonPattern ?? this.maroonPattern,
    maroonMuted: maroonMuted ?? this.maroonMuted,
    accentInk: accentInk ?? this.accentInk,
    gold: gold ?? this.gold,
    goldDeep: goldDeep ?? this.goldDeep,
    goldInk: goldInk ?? this.goldInk,
    shelf: shelf ?? this.shelf,
    cream: cream ?? this.cream,
    success: success ?? this.success,
    danger: danger ?? this.danger,
    reviewBorder: reviewBorder ?? this.reviewBorder,
    screenTitle: screenTitle ?? this.screenTitle,
    displayTitle: displayTitle ?? this.displayTitle,
    sectionTitle: sectionTitle ?? this.sectionTitle,
    bookTitle: bookTitle ?? this.bookTitle,
    itemTitle: itemTitle ?? this.itemTitle,
    yearNumeral: yearNumeral ?? this.yearNumeral,
    tocNumeral: tocNumeral ?? this.tocNumeral,
    meta: meta ?? this.meta,
    label: label ?? this.label,
  );

  @override
  ManuscriptTheme lerp(ThemeExtension<ManuscriptTheme>? other, double t) {
    if (other is! ManuscriptTheme) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    TextStyle s(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return ManuscriptTheme(
      naskh: t < 0.5 ? naskh : other.naskh,
      paper: c(paper, other.paper),
      paperRaised: c(paperRaised, other.paperRaised),
      ink: c(ink, other.ink),
      inkSoft: c(inkSoft, other.inkSoft),
      inkMuted: c(inkMuted, other.inkMuted),
      inkFaint: c(inkFaint, other.inkFaint),
      rule: c(rule, other.rule),
      leader: c(leader, other.leader),
      selected: c(selected, other.selected),
      maroon: c(maroon, other.maroon),
      maroonPattern: c(maroonPattern, other.maroonPattern),
      maroonMuted: c(maroonMuted, other.maroonMuted),
      accentInk: c(accentInk, other.accentInk),
      gold: c(gold, other.gold),
      goldDeep: c(goldDeep, other.goldDeep),
      goldInk: c(goldInk, other.goldInk),
      shelf: c(shelf, other.shelf),
      cream: c(cream, other.cream),
      success: c(success, other.success),
      danger: c(danger, other.danger),
      reviewBorder: c(reviewBorder, other.reviewBorder),
      screenTitle: s(screenTitle, other.screenTitle),
      displayTitle: s(displayTitle, other.displayTitle),
      sectionTitle: s(sectionTitle, other.sectionTitle),
      bookTitle: s(bookTitle, other.bookTitle),
      itemTitle: s(itemTitle, other.itemTitle),
      yearNumeral: s(yearNumeral, other.yearNumeral),
      tocNumeral: s(tocNumeral, other.tocNumeral),
      meta: s(meta, other.meta),
      label: s(label, other.label),
    );
  }
}

extension ManuscriptContext on BuildContext {
  ManuscriptTheme get manuscript =>
      Theme.of(this).extension<ManuscriptTheme>()!;
}
