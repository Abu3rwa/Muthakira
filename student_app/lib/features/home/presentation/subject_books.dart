/// The home shelf as five bound books: palette cover, gold frame, Naskh
/// name and one honest status line. Statistics come from the local library.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/manuscript/book_cover.dart';
import '../../subjects/domain/study_entities.dart';
import '../../subjects/presentation/study_ui.dart';
import 'manuscript_style.dart';

class SubjectBookData {
  const SubjectBookData({required this.subject, required this.stats});

  final Subject subject;
  final SubjectStats stats;
}

class SubjectBooks extends StatelessWidget {
  const SubjectBooks({super.key, required this.books, required this.onOpen});

  final List<SubjectBookData> books;
  final ValueChanged<Subject> onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.md,
          end: AppSpacing.md,
          top: 4,
          bottom: 12,
        ),
        itemCount: books.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: 10),
        itemBuilder: (BuildContext context, int index) {
          final SubjectBookData data = books[index];
          return SubjectBook(data: data, onTap: () => onOpen(data.subject));
        },
      ),
    );
  }
}

class SubjectBook extends StatelessWidget {
  const SubjectBook({super.key, required this.data, required this.onTap});

  final SubjectBookData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Subject subject = data.subject;
    final SubjectStats stats = data.stats;
    final String status = _statusLine(context, stats);
    return BookCover(
      family: bookFamilyFor(subject),
      icon: subjectIcon(subject.iconKey),
      title: subject.name,
      status: status.isEmpty ? null : status,
      progress: stats.lessons > 0 ? stats.progress : null,
      onTap: onTap,
      semanticLabel: status.isEmpty
          ? subject.name
          : '${subject.name}، $status',
    );
  }

  String _statusLine(BuildContext context, SubjectStats stats) {
    if (stats.dueCards > 0) {
      return localizedCount(context, context.l10n.homeBookDue(stats.dueCards));
    }
    if (stats.lessons > 0) {
      return context.l10n.homeBookLessons(
        context.fmt.integer(stats.completedLessons),
        context.fmt.integer(stats.lessons),
      );
    }
    return '';
  }
}
