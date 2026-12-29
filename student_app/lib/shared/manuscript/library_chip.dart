/// A quiet pill for filters and subject shortcuts.
library;

import 'package:flutter/material.dart';

import '../../core/theme/manuscript.dart';

class LibraryChip extends StatelessWidget {
  const LibraryChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final TextStyle style = Theme.of(context).textTheme.labelMedium!.copyWith(
      fontSize: 13,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      color: selected ? theme.ink : theme.inkSoft,
    );
    final Widget pill = Container(
      height: 32,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: selected ? theme.selected : theme.paperRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? theme.accentInk : theme.rule,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: theme.accentInk),
            const SizedBox(width: 5),
          ],
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(child: pill),
        ),
      ),
    );
  }
}
