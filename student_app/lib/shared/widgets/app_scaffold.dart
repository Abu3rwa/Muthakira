/// Page chrome shared by every screen: a titled app bar, or a centred,
/// width-capped form shell for the signed-out flows.
library;

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.showBack = true,
    this.floatingActionButton,
    this.bottom,
    this.footer,
    this.backdrop,
    this.centerTitle,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool showBack;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;

  /// A persistent bottom bar for primary navigation, so the controls that move
  /// through a flow stay reachable however long the content is.
  final Widget? footer;

  /// A full-bleed illustration behind the page, reaching the status bar. The
  /// app bar turns transparent and the body starts below it, so the art never
  /// swallows the title.
  final Widget? backdrop;

  /// Centres the app bar title; the rest of the app keeps its start alignment.
  final bool? centerTitle;

  @override
  Widget build(BuildContext context) {
    final bool art = backdrop != null;
    final Widget page = Scaffold(
      backgroundColor: art ? Colors.transparent : null,
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: showBack,
        actions: actions,
        bottom: bottom,
        centerTitle: centerTitle,
        backgroundColor: art ? Colors.transparent : null,
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: footer == null
          ? null
          : Material(
              elevation: 8,
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(top: false, child: footer!),
            ),
      body: SafeArea(top: false, child: child),
    );
    if (!art) return page;
    // The art sits behind the whole page, app bar included, while the body
    // still starts below the bar so scrolling content never runs under the
    // title.
    return Stack(fit: StackFit.expand, children: <Widget>[backdrop!, page]);
  }
}

/// Signed-out flows stay readable on a tablet but never stretch past 460dp.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.showBack = false,
    this.footer,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final bool showBack;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.gutterOf(context),
                AppSpacing.md,
                AppSpacing.gutterOf(context),
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (showBack)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                      ),
                    ),
                  if (title != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      title!,
                      style: text.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle!,
                      style: text.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  child,
                  if (footer != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A group of related settings or form fields.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.title, this.padding});

  final Widget child;
  final String? title;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (title != null) ...<Widget>[
              Text(title!, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
