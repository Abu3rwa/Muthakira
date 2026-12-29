import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/study_figure.dart';

void main() {
  group('figure tokens', () {
    test('splits text around one token', () {
      final List<FigureTokenPart> parts = splitFigureTokens(
        'انظر [[fig:cell-diagram]] ثم أجب',
      );
      expect(parts, hasLength(3));
      expect(parts[0].isFigure, isFalse);
      expect(parts[0].text, 'انظر ');
      expect(parts[1].isFigure, isTrue);
      expect(parts[1].key, 'cell-diagram');
      expect(parts[2].text, ' ثم أجب');
    });

    test('tolerates spacing and case in the token', () {
      expect(hasFigureToken('x [[ FIG : Map_1 ]] y'), isTrue);
      expect(figureKeysInText(<String>['[[FIG : Map_1 ]]']), {'Map_1'});
    });

    test('ignores a half-typed token', () {
      expect(hasFigureToken('انظر [[fig:cell'), isFalse);
      expect(splitFigureTokens('[[fig:cell'), hasLength(1));
    });

    test('an empty token leaves no figure part', () {
      final List<FigureTokenPart> parts = splitFigureTokens('a[[fig: ]]b');
      expect(parts.where((FigureTokenPart part) => part.isFigure), isEmpty);
    });

    test('collects unique keys across many fields', () {
      expect(
        figureKeysInText(<String>[
          '[[fig:a]]',
          'text [[fig:b]] more',
          'again [[fig:a]]',
        ]),
        {'a', 'b'},
      );
    });

    test('plain text has no tokens', () {
      expect(hasFigureToken('نص عادي'), isFalse);
      expect(splitFigureTokens('نص عادي').single.text, 'نص عادي');
    });
  });

  group('StudyFigure.fromJson', () {
    test('requires a key and content', () {
      expect(StudyFigure.fromJson(<String, Object?>{'figure_key': 'a'}), isNull);
      expect(
        StudyFigure.fromJson(<String, Object?>{
          'figure_key': 'a',
          'content': '  ',
        }),
        isNull,
      );
      expect(StudyFigure.fromJson('nope'), isNull);
    });

    test('reads the wire shape with defaults', () {
      final StudyFigure figure = StudyFigure.fromJson(<String, Object?>{
        'figure_key': 'cell',
        'subject': 'الأحياء',
        'format': 'html',
        'content': '<svg viewBox="0 0 1 1"></svg>',
        'title': 'الخلية',
        'alt_text': 'رسم الخلية',
        'display': 'zoomable',
        'content_version': 3,
        'targets': <String, Object?>{'lesson': 'l1'},
      })!;
      expect(figure.key, 'cell');
      expect(figure.subject, 'الأحياء');
      expect(figure.isInteractive, isFalse);
      expect(figure.accessibleLabel, 'رسم الخلية');
      expect(figure.display, 'zoomable');
      expect(figure.contentVersion, 3);
      expect(figure.targets['lesson'], 'l1');
    });

    test('falls back to svg for an unknown format', () {
      final StudyFigure figure = StudyFigure.fromJson(<String, Object?>{
        'figure_key': 'a',
        'format': 'swf',
        'content': '<svg viewBox="0 0 1 1"/>',
      })!;
      expect(figure.format, 'svg');
      expect(figure.display, 'full');
      expect(figure.contentVersion, 1);
    });

    test('the accessible label falls back to title then key', () {
      const StudyFigure titled = StudyFigure(
        key: 'k1',
        format: 'svg',
        content: '<svg/>',
        title: 'خريطة',
      );
      const StudyFigure bare = StudyFigure(
        key: 'k2',
        format: 'svg',
        content: '<svg/>',
      );
      expect(titled.accessibleLabel, 'خريطة');
      expect(bare.accessibleLabel, 'k2');
    });

    test('list and map helpers skip unparsable rows', () {
      final List<StudyFigure> figures = StudyFigure.listFromJson(<Object?>[
        <String, Object?>{'figure_key': 'a', 'content': '<svg/>'},
        <String, Object?>{'figure_key': 'b'},
        'nope',
      ]);
      expect(figures.map((StudyFigure figure) => figure.key), ['a']);
    });

    test('toJson round-trips content and metadata', () {
      const StudyFigure original = StudyFigure(
        key: 'cell',
        subject: 'الأحياء',
        format: 'svg',
        content: '<svg viewBox="0 0 10 10"/>',
        altText: 'الخلية',
        caption: 'شكل ١',
        display: 'inline',
        contentVersion: 2,
      );
      final StudyFigure restored = StudyFigure.fromJson(original.toJson())!;
      expect(restored.sameContent(original), isTrue);
      expect(restored.caption, 'شكل ١');
    });

    test('sameContent ignores the subject', () {
      const StudyFigure a = StudyFigure(
        key: 'x',
        subject: 'أ',
        format: 'svg',
        content: '<svg/>',
      );
      const StudyFigure b = StudyFigure(
        key: 'x',
        subject: 'ب',
        format: 'svg',
        content: '<svg/>',
      );
      expect(a.sameContent(b), isTrue);
    });
  });
}
