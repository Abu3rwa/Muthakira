/// The two session choices — automatic AI marking and the model-answer
/// reveal — shown on the pre-session screen and in the in-session options
/// sheet. Both surfaces share this panel so they never drift apart.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../domain/answer_models.dart';

/// What the AI switch promises, or why it cannot be switched on. A batch
/// session quotes one flat price for the whole run instead of a per-answer fee.
String aiMarkingNote(
  BuildContext context,
  AiMarkingOffer offer, {
  bool batch = false,
}) {
  if (!offer.enabled) {
    return offer.reason == 'AI_PRICE_NOT_CONFIGURED'
        ? context.l10n.aiPriceNotConfigured
        : context.l10n.aiDisabledNotice;
  }
  if (offer.credits == null) {
    return batch
        ? context.l10n.aiBatchGradeCostNote
        : context.l10n.aiGradeCostNote;
  }
  return batch
      ? context.l10n.aiBatchMarkingConsentBody(
          offer.credits!,
          context.fmt.integer(offer.credits!),
        )
      : context.l10n.aiMarkingConsentBody(offer.credits!);
}

/// The one paid action a student must approve before automatic marking is on.
Future<bool> confirmAiMarkingConsent(
  BuildContext context,
  int credits, {
  bool batch = false,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(dialogContext.l10n.aiMarkingConsentConfirmTitle),
      content: Text(
        batch
            ? dialogContext.l10n.aiBatchMarkingConsentConfirmBody(
                credits,
                dialogContext.fmt.integer(credits),
              )
            : dialogContext.l10n.aiMarkingConsentConfirmBody(credits),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(dialogContext.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(dialogContext.l10n.aiMarkingConsentTitle),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class PracticeOptionsPanel extends StatelessWidget {
  const PracticeOptionsPanel({
    super.key,
    required this.aiValue,
    required this.aiEnabled,
    required this.aiNote,
    required this.modelValue,
    required this.modelEnabled,
    required this.onAiChanged,
    required this.onModelChanged,
  });

  final bool aiValue;
  final bool aiEnabled;
  final String aiNote;
  final bool modelValue;
  final bool modelEnabled;
  final ValueChanged<bool> onAiChanged;
  final ValueChanged<bool> onModelChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionCard(
          child: SwitchListTile.adaptive(
            value: aiValue,
            onChanged: aiEnabled ? onAiChanged : null,
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.l10n.aiMarkingConsentTitle,
              style: context.text.bodyMedium,
            ),
            subtitle: Text(aiNote, style: context.text.bodySmall),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SectionCard(
          child: SwitchListTile.adaptive(
            value: modelValue,
            onChanged: modelEnabled ? onModelChanged : null,
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.l10n.modelAnswerToggleTitle,
              style: context.text.bodyMedium,
            ),
            subtitle: Text(
              context.l10n.modelAnswerToggleHint,
              style: context.text.bodySmall,
            ),
          ),
        ),
      ],
    );
  }
}
