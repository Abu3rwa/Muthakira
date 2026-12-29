/// The Manuscript shell chrome: a paper top bar with a menu/back button, a
/// contextual action row and the theme toggle, plus the page scaffold that
/// gives the bar its scrolled hairline.
library;

import 'package:flutter/material.dart';

import '../../app/app_context.dart';
import '../../core/theme/manuscript.dart';
import '../../core/theme/theme_controller.dart';
import '../widgets/motion.dart';

/// A 36dp circular icon button for the top bar. The tap target stays 48dp.
class TopBarAction extends StatelessWidget {
  const TopBarAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// A small gold dot marking that a filter is active.
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.paperRaised,
                        border: Border.all(color: theme.rule),
                      ),
                      child: Icon(icon, size: 19, color: theme.ink),
                    ),
                    if (badge)
                      PositionedDirectional(
                        top: -1,
                        end: -1,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.goldDeep,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Switches between light and dark; long-press offers light/dark/system.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  Future<void> _pickMode(BuildContext context) async {
    final ThemeController controller = context.themeController;
    final RenderBox button = context.findRenderObject()! as RenderBox;
    final RenderBox overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );
    final ThemeMode? picked = await showMenu<ThemeMode>(
      context: context,
      position: position,
      items: <PopupMenuEntry<ThemeMode>>[
        _modeItem(context, ThemeMode.light, context.l10n.themeLight),
        _modeItem(context, ThemeMode.dark, context.l10n.themeDark),
        _modeItem(context, ThemeMode.system, context.l10n.themeSystem),
      ],
    );
    if (picked != null) await controller.setThemeMode(picked);
  }

  PopupMenuItem<ThemeMode> _modeItem(
    BuildContext context,
    ThemeMode mode,
    String label,
  ) {
    final bool checked = context.themeController.themeMode == mode;
    return CheckedPopupMenuItem<ThemeMode>(
      value: mode,
      checked: checked,
      child: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final bool light = Theme.of(context).brightness == Brightness.light;
    final String label = light
        ? context.l10n.themeSwitchToDark
        : context.l10n.themeSwitchToLight;
    final Color iconColor = light ? theme.goldInk : theme.goldDeep;
    final Duration duration = reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Builder(
          builder: (BuildContext buttonContext) => SizedBox(
            width: 48,
            height: 48,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.themeController.setThemeMode(
                  light ? ThemeMode.dark : ThemeMode.light,
                ),
                onLongPress: () => _pickMode(buttonContext),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.paperRaised,
                      border: Border.all(color: theme.rule),
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: duration,
                        transitionBuilder: (Widget child, Animation<double> a) {
                          return RotationTransition(
                            turns: Tween<double>(
                              begin: -0.25,
                              end: 0,
                            ).animate(a),
                            child: FadeTransition(opacity: a, child: child),
                          );
                        },
                        child: Icon(
                          light
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          key: ValueKey<bool>(light),
                          size: 18,
                          color: iconColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LibraryTopBar extends StatelessWidget implements PreferredSizeWidget {
  const LibraryTopBar({
    super.key,
    this.title,
    this.actions = const <Widget>[],
    this.menu = false,
    this.showBack = true,
    this.bordered = false,
    this.titleVisible = true,
    this.onMenu,
  });

  final String? title;
  final List<Widget> actions;

  /// Tab-root screens open the drawer; pushed screens show a back arrow.
  final bool menu;
  final bool showBack;

  /// Draws the 1px hairline after the page has scrolled.
  final bool bordered;

  /// Subject detail fades its title in once the header scrolls away.
  final bool titleVisible;
  final VoidCallback? onMenu;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final Duration duration = reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return AppBar(
      backgroundColor: theme.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      leadingWidth: 56,
      leading: menu
          ? Center(
              child: TopBarAction(
                icon: Icons.menu_rounded,
                tooltip: context.l10n.menuOpen,
                onPressed:
                    onMenu ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
              ),
            )
          : showBack
          ? Center(
              child: TopBarAction(
                icon: Directionality.of(context) == TextDirection.rtl
                    ? Icons.arrow_forward_rounded
                    : Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            )
          : null,
      title: title == null
          ? null
          : AnimatedOpacity(
              opacity: titleVisible ? 1 : 0,
              duration: duration,
              child: Text(
                title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.screenTitle.copyWith(color: theme.ink),
              ),
            ),
      actions: <Widget>[
        ...actions,
        const ThemeToggleButton(),
        const SizedBox(width: 4),
      ],
      shape: Border(
        bottom: BorderSide(
          color: bordered ? theme.rule : Colors.transparent,
        ),
      ),
    );
  }
}

/// The scaffold used by the five Manuscript screens. It owns the top bar and
/// watches the page's scrollable so the hairline appears once content moves.
class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.child,
    this.title,
    this.actions = const <Widget>[],
    this.menu = false,
    this.showBack = true,
    this.fadeTitle = false,
    this.floatingActionButton,
  });

  final Widget child;
  final String? title;
  final List<Widget> actions;
  final bool menu;
  final bool showBack;

  /// When true the title only appears after 80px of scroll (subject detail).
  final bool fadeTitle;
  final Widget? floatingActionButton;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  bool _bordered = false;
  bool _titleVisible = true;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final double pixels = notification.metrics.pixels;
    final bool bordered = pixels > 2;
    final bool titleVisible = !widget.fadeTitle || pixels > 80;
    if (bordered != _bordered || titleVisible != _titleVisible) {
      setState(() {
        _bordered = bordered;
        _titleVisible = titleVisible;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.manuscript.paper,
      appBar: LibraryTopBar(
        title: widget.title,
        actions: widget.actions,
        menu: widget.menu,
        showBack: widget.showBack,
        bordered: _bordered,
        titleVisible: _titleVisible,
        onMenu: () => Scaffold.maybeOf(context)?.openDrawer(),
      ),
      floatingActionButton: widget.floatingActionButton,
      body: SafeArea(
        top: false,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
      ),
    );
  }
}
