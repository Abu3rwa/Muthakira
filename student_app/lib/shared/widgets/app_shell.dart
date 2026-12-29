/// Bottom navigation and drawer host for the five signed-in tabs.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_context.dart';
import '../../core/theme/manuscript.dart';
import 'app_drawer.dart';
import 'sign_out.dart';

/// The tab bar stays hidden during a practice run so the answer surface owns
/// the screen; the setup screen keeps it.
bool showsTabBar(String location) =>
    !location.startsWith('/practice/session/') &&
    !location.startsWith('/practice/adaptive/');

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, this.location = ''});

  final StatefulNavigationShell shell;

  /// The current matched location, used to hide the tab bar during a run.
  final String location;

  void _select(int index) => shell.goBranch(
    index,
    initialLocation: index == shell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.manuscript.paper,
      drawer: AppDrawer(
        location: location,
        onBranch: _select,
        onSignOut: () {
          Navigator.of(context).pop();
          confirmSignOut(context);
        },
      ),
      body: shell,
      bottomNavigationBar: showsTabBar(location)
          ? _ManuscriptTabBar(
              currentIndex: shell.currentIndex,
              onSelect: _select,
            )
          : null,
    );
  }
}

class _ManuscriptTabBar extends StatelessWidget {
  const _ManuscriptTabBar({
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final List<(IconData, IconData, String)> tabs = <(IconData, IconData, String)>[
      (Icons.home_outlined, Icons.home_rounded, context.l10n.home),
      (
        Icons.auto_stories_outlined,
        Icons.auto_stories,
        context.l10n.navSubjects,
      ),
      (Icons.inventory_2_outlined, Icons.inventory_2, context.l10n.exams),
      (Icons.edit_note_outlined, Icons.edit_note, context.l10n.practice),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
        context.l10n.wallet,
      ),
    ];
    return Material(
      color: theme.paper,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.rule)),
        ),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: <Widget>[
                for (int index = 0; index < tabs.length; index += 1)
                  _TabItem(
                    icon: tabs[index].$1,
                    selectedIcon: tabs[index].$2,
                    label: tabs[index].$3,
                    selected: index == currentIndex,
                    onTap: () => onSelect(index),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final Color color = selected ? theme.accentInk : theme.inkMuted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(selected ? selectedIcon : icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? theme.goldDeep : Colors.transparent,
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
