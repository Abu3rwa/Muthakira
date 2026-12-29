/// Shared type and digit rules for the Manuscript home tab: Naskh for Arabic
/// display titles, the UI font for Latin, and locale digits inside plurals.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/digits.dart';

bool manuscriptReadingFamily(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

TextStyle manuscriptTitleStyle(
  BuildContext context, {
  required double size,
  required Color color,
  FontWeight weight = FontWeight.w700,
  double? height,
}) {
  final TextStyle base =
      Theme.of(context).textTheme.titleMedium ?? const TextStyle();
  return base.copyWith(
    fontFamily: manuscriptReadingFamily(context)
        ? AppType.readingFamily
        : AppType.uiFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
    letterSpacing: 0,
  );
}

/// ICU plural strings interpolate the raw count; Arabic needs its own digits,
/// so every plural result is passed through here before display.
String localizedCount(BuildContext context, String text) =>
    switch (context.fmt.digitStyle) {
      DigitStyle.arabicIndic => toArabicIndicDigits(text),
      DigitStyle.western => toWesternDigits(text),
    };

/// A Manuscript section title with a quiet text action on the end side.
class ManuscriptSectionHeader extends StatelessWidget {
  const ManuscriptSectionHeader({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: manuscriptTitleStyle(
              context,
              size: 17,
              color: ManuscriptColors.of(context).ink,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, AppSpacing.minTapTarget),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: context.text.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.scheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
