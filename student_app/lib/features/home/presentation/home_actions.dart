/// Four quiet round shortcuts. Only the activities tile can carry the gold
/// "new" dot, and only until the student opens it once.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/tokens.dart';

class HomeActions extends StatefulWidget {
  const HomeActions({
    super.key,
    required this.onActivities,
    required this.onAdaptive,
    required this.onMaterials,
    required this.onExams,
  });

  final VoidCallback onActivities;
  final VoidCallback onAdaptive;
  final VoidCallback onMaterials;
  final VoidCallback onExams;

  @override
  State<HomeActions> createState() => _HomeActionsState();
}

class _HomeActionsState extends State<HomeActions> {
  bool _initialized = false;
  bool _showNew = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _showNew = !context.services.prefs.activitiesSeen;
  }

  void _openActivities() {
    if (_showNew) {
      setState(() => _showNew = false);
      unawaited(context.services.prefs.setActivitiesSeen());
    }
    widget.onActivities();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<HomeAction> actions = <HomeAction>[
      HomeAction(
        icon: Icons.extension_outlined,
        label: l10n.activitiesTitle,
        onTap: _openActivities,
        isNew: _showNew,
      ),
      HomeAction(
        icon: Icons.track_changes_rounded,
        label: l10n.homeActionAdaptive,
        onTap: widget.onAdaptive,
      ),
      HomeAction(
        icon: Icons.sticky_note_2_outlined,
        label: l10n.homeActionMaterials,
        onTap: widget.onMaterials,
      ),
      HomeAction(
        icon: Icons.inventory_2_outlined,
        label: l10n.homeActionExamBank,
        onTap: widget.onExams,
      ),
    ];
    final double width = MediaQuery.sizeOf(context).width;
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    final bool compact = scale > 1.3 || width < 340;
    if (compact) {
      return Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _ActionRow(
                  action: actions[0],
                  newLabel: l10n.homeNewBadge,
                ),
              ),
              Expanded(
                child: _ActionRow(
                  action: actions[1],
                  newLabel: l10n.homeNewBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              Expanded(
                child: _ActionRow(
                  action: actions[2],
                  newLabel: l10n.homeNewBadge,
                ),
              ),
              Expanded(
                child: _ActionRow(
                  action: actions[3],
                  newLabel: l10n.homeNewBadge,
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final HomeAction action in actions)
          SizedBox(
            width: 68,
            child: _ActionCircle(action: action, newLabel: l10n.homeNewBadge),
          ),
      ],
    );
  }
}

class HomeAction {
  const HomeAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isNew = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isNew;
}

class _ActionCircle extends StatefulWidget {
  const _ActionCircle({required this.action, required this.newLabel});

  final HomeAction action;
  final String newLabel;

  @override
  State<_ActionCircle> createState() => _ActionCircleState();
}

class _ActionCircleState extends State<_ActionCircle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return Semantics(
      button: true,
      label: widget.action.isNew
          ? '${widget.action.label}، ${widget.newLabel}'
          : widget.action.label,
      onTap: widget.action.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (TapDownDetails _) => setState(() => _pressed = true),
        onTapUp: (TapUpDetails _) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.action.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedContainer(
                  duration: AppDurations.fast,
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _pressed ? colors.selectedTint : colors.paperRaised,
                    border: Border.all(color: colors.homeRule),
                  ),
                  child: Icon(widget.action.icon, size: 22, color: colors.ink),
                ),
                if (widget.action.isNew)
                  PositionedDirectional(
                    top: 0,
                    end: 0,
                    child: _NewDot(newLabel: widget.newLabel),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 30,
              child: Text(
                widget.action.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  height: 1.25,
                  color: colors.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatefulWidget {
  const _ActionRow({required this.action, required this.newLabel});

  final HomeAction action;
  final String newLabel;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return Semantics(
      button: true,
      label: widget.action.isNew
          ? '${widget.action.label}، ${widget.newLabel}'
          : widget.action.label,
      onTap: widget.action.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (TapDownDetails _) => setState(() => _pressed = true),
        onTapUp: (TapUpDetails _) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.action.onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  AnimatedContainer(
                    duration: AppDurations.fast,
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _pressed
                          ? colors.selectedTint
                          : colors.paperRaised,
                      border: Border.all(color: colors.homeRule),
                    ),
                    child: Icon(
                      widget.action.icon,
                      size: 20,
                      color: colors.ink,
                    ),
                  ),
                  if (widget.action.isNew)
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: _NewDot(newLabel: widget.newLabel),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  widget.action.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    height: 1.25,
                    color: colors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewDot extends StatelessWidget {
  const _NewDot({required this.newLabel});

  final String newLabel;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    final Brightness brightness = Theme.of(context).brightness;
    final Color canvas = brightness == Brightness.dark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    return Semantics(
      label: newLabel,
      child: Container(
        width: 13,
        height: 13,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, color: canvas),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.goldDeep,
          ),
        ),
      ),
    );
  }
}
