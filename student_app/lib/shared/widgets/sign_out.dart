/// The one sign-out confirmation shared by Profile and the drawer.
library;

import 'package:flutter/material.dart';

import '../../app/app_context.dart';

/// Shows the existing confirmation dialog, then signs out when confirmed.
Future<void> confirmSignOut(BuildContext context) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(context.l10n.logoutConfirmTitle),
      content: Text(context.l10n.logoutConfirmBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(context.l10n.logout),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) await context.auth.logout();
}
