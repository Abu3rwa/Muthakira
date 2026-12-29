/// The drawer's language entry: pick Arabic or English, saved immediately.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/manuscript.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/manuscript/library_top_bar.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return LibraryPage(
      title: context.l10n.appLanguage,
      child: ListenableBuilder(
        listenable: context.localeController,
        builder: (BuildContext context, Widget? _) {
          final bool arabic = context.localeController.isArabic;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: <Widget>[
              Text(
                context.l10n.appLanguageHint,
                style: theme.meta,
              ),
              const SizedBox(height: AppSpacing.md),
              _LanguageOption(
                label: context.l10n.languageArabic,
                selected: arabic,
                onTap: () => context.localeController.setLanguage('ar'),
              ),
              const SizedBox(height: AppSpacing.sm),
              _LanguageOption(
                label: context.l10n.languageEnglish,
                selected: !arabic,
                onTap: () => context.localeController.setLanguage('en'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? theme.selected : theme.paperRaised,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: AppSpacing.minTapTarget,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? theme.accentInk : theme.rule,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 20,
                  color: selected ? theme.accentInk : theme.leader,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: theme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
