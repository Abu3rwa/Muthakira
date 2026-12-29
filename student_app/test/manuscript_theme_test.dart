import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/theme/manuscript.dart';
import 'package:student_app/core/theme/tokens.dart';
import 'package:student_app/features/subjects/presentation/study_ui.dart';

double _contrast(Color a, Color b) {
  final double high = math.max(a.computeLuminance(), b.computeLuminance());
  final double low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  final ManuscriptTheme light = ManuscriptTheme.light();
  final ManuscriptTheme dark = ManuscriptTheme.dark();

  void expectText(String name, Color foreground, Color background) {
    expect(
      _contrast(foreground, background),
      greaterThanOrEqualTo(4.5),
      reason: name,
    );
  }

  void expectIcon(String name, Color foreground, Color background) {
    expect(
      _contrast(foreground, background),
      greaterThanOrEqualTo(3.0),
      reason: name,
    );
  }

  test('light text pairs keep the 4.5:1 floor', () {
    expectText('ink on paper', light.ink, light.paper);
    expectText('ink on paperRaised', light.ink, light.paperRaised);
    expectText('inkSoft on paper', light.inkSoft, light.paper);
    expectText('inkMuted on paper', light.inkMuted, light.paper);
    expectText('inkMuted on paperRaised', light.inkMuted, light.paperRaised);
    expectText('cream on maroon', light.cream, light.maroon);
    expectText('maroonMuted on maroon', light.maroonMuted, light.maroon);
    expectText('accentInk on paper', light.accentInk, light.paper);
    expectText('accentInk on selected', light.accentInk, light.selected);
    expectText('ink on selected', light.ink, light.selected);
    expectText('goldInk on paper', light.goldInk, light.paper);
    expectText('goldInk on selected', light.goldInk, light.selected);
    expectText('danger on paper', light.danger, light.paper);
    expectText('success on paper', light.success, light.paper);
  });

  test('dark text pairs keep the 4.5:1 floor', () {
    expectText('ink on paper', dark.ink, dark.paper);
    expectText('ink on paperRaised', dark.ink, dark.paperRaised);
    expectText('inkSoft on paper', dark.inkSoft, dark.paper);
    expectText('inkMuted on paper', dark.inkMuted, dark.paper);
    expectText('inkMuted on paperRaised', dark.inkMuted, dark.paperRaised);
    expectText('cream on maroon', dark.cream, dark.maroon);
    expectText('maroonMuted on maroon', dark.maroonMuted, dark.maroon);
    expectText('accentInk on paper', dark.accentInk, dark.paper);
    expectText('accentInk on selected', dark.accentInk, dark.selected);
    expectText('ink on selected', dark.ink, dark.selected);
    expectText('goldInk on paper', dark.goldInk, dark.paper);
    expectText('goldInk on selected', dark.goldInk, dark.selected);
    expectText('danger on paper', dark.danger, dark.paper);
    expectText('success on paper', dark.success, dark.paper);
  });

  test('icon pairs keep the 3:1 floor', () {
    expectIcon('menu icon on paper', light.inkMuted, light.paper);
    expectIcon('menu icon on paper (dark)', dark.inkMuted, dark.paper);
    expectIcon('accent icon on paper', light.accentInk, light.paper);
    expectIcon('accent icon on paper (dark)', dark.accentInk, dark.paper);
    // The toggle icon sits on a paperRaised circle: goldDeep is too light in
    // light mode, so the light instance inherits goldInk there.
    expectIcon('toggle icon on paperRaised', light.goldInk, light.paperRaised);
    expectIcon(
      'toggle icon on paperRaised (dark)',
      dark.goldDeep,
      dark.paperRaised,
    );
    expectIcon('coin on paper', light.goldInk, light.paper);
    expectIcon('coin on paper (dark)', dark.goldInk, dark.paper);
    expectIcon('done icon on paper', light.success, light.paper);
    expectIcon('done icon on paper (dark)', dark.success, dark.paper);
    expectIcon('danger icon on paper', light.danger, light.paper);
  });

  test('book covers keep cream and muted readable in both modes', () {
    for (final BookFamily family in BookFamily.values) {
      expectText('${family.name} cream on cover', light.cream, family.cover);
      expectText(
        '${family.name} muted on cover',
        family.muted,
        family.cover,
      );
      expectIcon('${family.name} gold icon on cover', light.gold, family.cover);
    }
  });

  test('display roles use Naskh in Arabic and the UI font in English', () {
    expect(light.screenTitle.fontFamily, AppType.readingFamily);
    expect(light.displayTitle.fontFamily, AppType.readingFamily);
    expect(light.sectionTitle.fontFamily, AppType.readingFamily);
    expect(light.meta.fontFamily, AppType.uiFamily);
    expect(light.label.fontFamily, AppType.uiFamily);

    final ManuscriptTheme latin = ManuscriptTheme.light(naskh: false);
    expect(latin.screenTitle.fontFamily, AppType.uiFamily);
    expect(latin.bookTitle.fontFamily, AppType.uiFamily);
    expect(latin.yearNumeral.fontFamily, AppType.uiFamily);
    expect(ManuscriptTheme.dark(naskh: false).sectionTitle.fontFamily,
        AppType.uiFamily);
  });

  test('book titles and numerals carry their gold and cream colours', () {
    expect(light.bookTitle.color, light.cream);
    expect(dark.bookTitle.color, dark.cream);
    expect(light.yearNumeral.color, light.gold);
    expect(dark.yearNumeral.color, dark.gold);
    expect(light.tocNumeral.color, light.goldDeep);
  });
}
