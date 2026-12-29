/// A section title, a flexible hairline and an optional trailing count.
library;

import 'package:flutter/material.dart';

import '../../core/theme/manuscript.dart';

class SectionRule extends StatelessWidget {
  const SectionRule({super.key, required this.title, this.meta});

  final String title;
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.sectionTitle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(height: 1, color: theme.rule),
        ),
        if (meta != null) ...<Widget>[
          const SizedBox(width: 10),
          Text(
            meta!,
            maxLines: 1,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              color: theme.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}
