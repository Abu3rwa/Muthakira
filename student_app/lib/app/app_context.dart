/// One-line access to services, localisation and formatting from any widget.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/audio/sound_controller.dart';
import '../core/l10n/formatters.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/l10n/locale_controller.dart';
import '../core/theme/theme_controller.dart';
import '../features/activities/domain/activity_repository.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/subjects/domain/study_ai.dart';
import '../features/subjects/domain/study_ai_store.dart';
import '../features/subjects/domain/study_repository.dart';
import '../features/subjects/domain/study_session.dart';
import '../features/wallet/presentation/wallet_controller.dart';
import 'app_services.dart';

extension AppContext on BuildContext {
  AppServices get services => Provider.of<AppServices>(this, listen: false);
  AuthController get auth => services.auth;
  WalletController get walletController => services.wallet;
  LocaleController get localeController => services.locale;
  ThemeController get themeController => services.theme;
  SoundController get sound => services.sound;
  ActivitiesRepository get activities => services.activitiesRepository;
  StudyLibraryRepository get studyLibrary => services.studyRepository;
  StudyCardRepository get studyCards => services.studyRepository;
  StudyAiRepository get studyAi => services.studyAiRepository;
  StudyAiStore get studyAiStore => services.studyAiStore;
  StudyAccess get studyAccess => services.studyAccess;

  AppLocalizations get l10n => AppLocalizations.of(this);
  Formatters get fmt => Provider.of<Formatters>(this);
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;

  /// One shared refresh after every paid AI call — success, timeout recovery
  /// or failure — so the balance never shows a stale number.
  Future<void> refreshWalletAfterAi() => walletController.refresh();

  void snack(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// The source-chip label for a question's worth. Whole counts take the
/// locale's plural form ("٣ درجات"); fractions keep the singular
/// ("٢٫٥ درجة"), which is how Arabic reads them.
extension MarksWorthText on AppLocalizations {
  String marksWorthOf(num marks, Formatters fmt) =>
      marks == marks.roundToDouble()
      ? marksWorth(marks.round())
      : marksWorthDecimal(fmt.marks(marks));
}
