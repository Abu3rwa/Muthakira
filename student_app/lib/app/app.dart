/// The widget tree root: providers, theme, locale and the router.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/l10n/formatters.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/l10n/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../features/subjects/presentation/asset_scope.dart';
import '../shared/widgets/offline_banner.dart';
import 'app_router.dart';
import 'app_services.dart';

class BakirApp extends StatefulWidget {
  const BakirApp({super.key, required this.services});

  final AppServices services;

  @override
  State<BakirApp> createState() => _BakirAppState();
}

class _BakirAppState extends State<BakirApp> {
  late final GoRouter _router = AppRouter.create(widget.services);

  @override
  Widget build(BuildContext context) {
    final AppServices services = widget.services;
    return MultiProvider(
      providers: [
        Provider<AppServices>.value(value: services),
        ChangeNotifierProvider<LocaleController>.value(value: services.locale),
        ChangeNotifierProvider<ThemeController>.value(value: services.theme),
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          services.locale,
          services.theme,
        ]),
        builder: (BuildContext context, Widget? _) {
          final bool naskh = services.locale.languageCode == 'ar';
          return Provider<Formatters>.value(
            value: Formatters(
              locale: services.locale.languageCode,
              digitStyle: services.theme.digitStyle,
            ),
            child: LibraryAssetScope(
              downloads: services.studyDownloads,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                onGenerateTitle: (BuildContext context) =>
                    AppLocalizations.of(context).appName,
                theme: AppTheme.light(naskh: naskh),
                darkTheme: AppTheme.dark(naskh: naskh),
                themeMode: services.theme.themeMode,
                locale: services.locale.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                routerConfig: _router,
                builder: (BuildContext context, Widget? child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(services.theme.textScale),
                    ),
                    child: OfflineBannerHost(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
