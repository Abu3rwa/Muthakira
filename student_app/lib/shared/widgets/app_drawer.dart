/// The Manuscript drawer: student header on maroon, study/account/app groups,
/// the appearance control and the shared sign-out flow.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_context.dart';
import '../../app/app_routes.dart';
import '../../core/theme/manuscript.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/screen_state.dart';
import '../../features/auth/domain/entities.dart';
import '../../features/wallet/domain/entities.dart';
import '../../features/wallet/presentation/wallet_controller.dart';
import '../labels.dart';
import '../manuscript/star_pattern.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.location,
    required this.onBranch,
    required this.onSignOut,
  });

  /// The current matched location, so the selected row follows navigation.
  final String location;

  /// Switches the shell branch (home, subjects, exams, practice, wallet).
  final ValueChanged<int> onBranch;

  /// Runs the existing sign-out flow from a stable context.
  final VoidCallback onSignOut;

  void _openTab(BuildContext context, int index) {
    Navigator.of(context).pop();
    onBranch(index);
  }

  void _openPage(BuildContext context, String target) {
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push<void>(target);
  }

  bool _at(String path, String root) =>
      path == root || path.startsWith('$root/');

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final String path = location.split('?').first;
    final bool onMaterials = _at(path, Routes.materials);
    final bool onPractice = _at(path, Routes.practice) && !onMaterials;
    return Drawer(
      width: math.min(304, MediaQuery.sizeOf(context).width * 0.84),
      backgroundColor: theme.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          end: Radius.circular(22),
        ),
      ),
      child: Semantics(
        label: context.l10n.drawerLabel,
        container: true,
        child: Column(
          children: <Widget>[
            _Header(
              onProfile: () => _openPage(context, Routes.profile),
              onTopUp: () => _openPage(context, Routes.packages),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
                children: <Widget>[
                  _GroupLabel(context.l10n.drawerStudy),
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    label: context.l10n.home,
                    selected: path == Routes.home,
                    onTap: () => _openTab(context, 0),
                  ),
                  _DrawerItem(
                    icon: Icons.auto_stories_outlined,
                    label: context.l10n.navSubjects,
                    selected: _at(path, Routes.subjects),
                    onTap: () => _openTab(context, 1),
                  ),
                  _DrawerItem(
                    icon: Icons.inventory_2_outlined,
                    label: context.l10n.exams,
                    selected: _at(path, Routes.exams),
                    onTap: () => _openTab(context, 2),
                  ),
                  _DrawerItem(
                    icon: Icons.edit_note_outlined,
                    label: context.l10n.practice,
                    selected: onPractice,
                    onTap: () => _openTab(context, 3),
                  ),
                  _DrawerItem(
                    icon: Icons.widgets_outlined,
                    label: context.l10n.activitiesTitle,
                    selected: _at(path, Routes.activities),
                    onTap: () => _openPage(context, Routes.activities),
                  ),
                  _DrawerItem(
                    icon: Icons.summarize_outlined,
                    label: context.l10n.homeActionMaterials,
                    selected: onMaterials,
                    onTap: () => _openPage(context, Routes.materials),
                  ),
                  _GroupLabel(context.l10n.drawerAccount),
                  _DrawerItem(
                    icon: Icons.person_outline_rounded,
                    label: context.l10n.profile,
                    selected: _at(path, Routes.profile),
                    onTap: () => _openPage(context, Routes.profile),
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: context.l10n.paymentsTitle,
                    selected: _at(path, Routes.payments),
                    onTap: () => _openPage(context, Routes.payments),
                  ),
                  _DrawerItem(
                    icon: Icons.account_balance_wallet_outlined,
                    label: context.l10n.wallet,
                    selected: _at(path, Routes.wallet),
                    onTap: () => _openTab(context, 4),
                  ),
                  _GroupLabel(context.l10n.drawerApp),
                  _DrawerItem(
                    icon: Icons.tune_rounded,
                    label: context.l10n.settingsTitle,
                    selected: _at(path, Routes.settings),
                    onTap: () => _openPage(context, Routes.settings),
                  ),
                  _DrawerItem(
                    icon: Icons.translate_rounded,
                    label: context.l10n.appLanguage,
                    selected: _at(path, Routes.language),
                    trailing: context.localeController.isArabic
                        ? context.l10n.languageArabic
                        : context.l10n.languageEnglish,
                    onTap: () => _openPage(context, Routes.language),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      22,
                      0,
                      22,
                      AppSpacing.xs,
                    ),
                    child: Text(
                      context.l10n.drawerAppearance,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.inkMuted,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsetsDirectional.symmetric(horizontal: 16),
                    child: _AppearanceControl(),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.rule)),
              ),
              child: SafeArea(
                top: false,
                child: InkWell(
                  onTap: onSignOut,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.logout_rounded, size: 20, color: theme.danger),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            context.l10n.logout,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: theme.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onProfile, required this.onTopUp});

  final VoidCallback onProfile;
  final VoidCallback onTopUp;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Container(
      width: double.infinity,
      color: theme.maroon,
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            top: -28,
            end: -30,
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: ClipOval(
                  child: CustomPaint(
                    size: const Size(150, 150),
                    painter: StarPatternPainter(color: theme.maroonPattern),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ListenableBuilder(
                    listenable: context.auth,
                    builder: (BuildContext context, Widget? _) {
                      final AppUser? user = context.auth.user;
                      final StudentProfile? profile = context.auth.profile;
                      final String name = user?.name.trim() ?? '';
                      final String initial = name.isEmpty
                          ? '?'
                          : String.fromCharCode(name.runes.first);
                      final String meta = <String>[
                        if (classLabel(context, profile?.classLevel) != null)
                          classLabel(context, profile?.classLevel)!,
                        if (streamLabel(context, profile?.stream) != null)
                          streamLabel(context, profile?.stream)!,
                      ].join(' · ');
                      return InkWell(
                        onTap: onProfile,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: theme.maroonPattern,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: theme.gold.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  initial,
                                  style: theme.sectionTitle.copyWith(
                                    fontSize: 18,
                                    color: theme.cream,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      name.isEmpty ? '—' : name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.sectionTitle.copyWith(
                                        fontSize: 18,
                                        color: theme.cream,
                                      ),
                                    ),
                                    if (meta.isNotEmpty)
                                      Text(
                                        meta,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              fontSize: 11,
                                              color: theme.maroonMuted,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _BalancePill(onTap: onTopUp),
                      const SizedBox(width: AppSpacing.xs),
                      TextButton(
                        onPressed: onTopUp,
                        style: TextButton.styleFrom(
                          foregroundColor: theme.gold,
                          minimumSize: const Size(48, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                        ),
                        child: Text(
                          context.l10n.topUpShort,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: theme.gold,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const Color goldLight = Color(0xFFF3D9A0);
    return ListenableBuilder(
      listenable: context.walletController,
      builder: (BuildContext context, Widget? _) {
        final WalletController wallet = context.walletController;
        final bool data = wallet.state is ScreenData<WalletSnapshot>;
        final String amount = data ? context.fmt.integer(wallet.available) : '—';
        return Semantics(
          button: true,
          label: data
              ? context.l10n.homeBalanceSemantics(amount)
              : context.l10n.walletUnavailable,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: Container(
              height: 40,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: goldLight.withValues(alpha: 0.7)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.monetization_on_outlined,
                    size: 16,
                    color: goldLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    amount,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: goldLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(22, 14, 22, 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.manuscript.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? theme.selected : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              height: 44,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? theme.accentInk : theme.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected ? theme.ink : theme.inkSoft,
                      ),
                    ),
                  ),
                  if (trailing != null)
                    Text(
                      trailing!,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        color: theme.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceControl extends StatelessWidget {
  const _AppearanceControl();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final ThemeController controller = context.themeController;
    final List<(ThemeMode, IconData, String)> options =
        <(ThemeMode, IconData, String)>[
          (ThemeMode.light, Icons.light_mode_outlined, context.l10n.themeLight),
          (ThemeMode.dark, Icons.dark_mode_outlined, context.l10n.themeDark),
          (
            ThemeMode.system,
            Icons.brightness_auto_outlined,
            context.l10n.themeSystem,
          ),
        ];
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: theme.paperRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.rule),
      ),
      child: Row(
        children: <Widget>[
          for (final (ThemeMode mode, IconData icon, String label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: controller.themeMode == mode,
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => controller.setThemeMode(mode),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: controller.themeMode == mode
                          ? theme.maroon
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          icon,
                          size: 15,
                          color: controller.themeMode == mode
                              ? theme.gold
                              : theme.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontSize: 11,
                                    fontWeight: controller.themeMode == mode
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: controller.themeMode == mode
                                        ? theme.cream
                                        : theme.inkSoft,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
