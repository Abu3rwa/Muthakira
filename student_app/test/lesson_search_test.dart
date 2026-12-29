import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/lesson_search.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';

Lesson _lesson({List<LessonPart> parts = const <LessonPart>[], String content = ''}) => Lesson(
      id: 'lesson-1',
      portableId: 'srv:lesson-1',
      chapterId: 'chapter-1',
      title: 'السرعة المتوسطة',
      position: 0,
      content: content,
      topicKeys: const <String>[],
      pageSegments: const <PageSegment>[],
      revision: 1,
      parts: parts,
      contentVersion: 2,
    );

LessonPart _part(String id, String role, List<StudyBlock> blocks, {String? heading}) =>
    LessonPart(id: id, role: role, heading: heading, blocks: blocks);

StudyBlock _block(String id, String type, Map<String, Object?> data) =>
    StudyBlock(id: id, type: type, data: data);

void main() {
  test('normalization folds Arabic diacritics and letter variants for matching', () {
    expect(normalizeLessonSearchText('القُرْآنُ'), 'القران');
    expect(normalizeLessonSearchText('الصَّلاة'), 'الصلاه');
    expect(normalizeLessonSearchText('مُسْتَشْفَى'), 'مستشفي');
    expect(normalizeLessonSearchText('  ENERGY  '), 'energy');
  });

  test('a diacritic-insensitive query still shows the original wording', () {
    final Lesson lesson = _lesson(parts: <LessonPart>[
      _part('explanation', 'explanation', <StudyBlock>[
        _block('text-1', 'text', <String, Object?>{
          'text': <String, Object?>{'text': 'تُقاس السُّرْعَة بوحدة المتر لكل ثانية.'},
        }),
      ], heading: 'السرعة'),
    ]);

    final List<LessonSearchHit> hits = searchLesson(lesson, 'السرعة');

    expect(hits, hasLength(2));
    final LessonSearchHit blockHit = hits.firstWhere((LessonSearchHit hit) => hit.blockId == 'text-1');
    expect(blockHit.snippet, contains('السُّرْعَة'));
    expect(blockHit.partId, 'explanation');
  });

  test('search reaches tables, charts, timelines, documents and media transcripts', () {
    final Lesson lesson = _lesson(parts: <LessonPart>[
      _part('figures', 'explanation', <StudyBlock>[
        _block('chart-1', 'chart', <String, Object?>{
          'title': <String, Object?>{'text': 'توزيع السكان'},
          'data_description': <String, Object?>{'text': 'يزداد السكان نحو الشمال.'},
        }),
        _block('timeline-1', 'timeline', <String, Object?>{
          'entries': <Object?>[
            <String, Object?>{
              'source_date_label': '1945',
              'title': <String, Object?>{'text': 'نهاية الحرب العالمية'},
            },
          ],
        }),
        _block('document-1', 'document', <String, Object?>{
          'metadata': <String, Object?>{'title': <String, Object?>{'text': 'معاهدة الصلح'}},
          'transcription': <Object?>[
            <String, Object?>{
              'id': 'doc-text',
              'type': 'text',
              'data': <String, Object?>{'text': <String, Object?>{'text': 'اتفق الطرفان على وقف القتال.'}},
            },
          ],
        }),
        _block('audio-1', 'audio', <String, Object?>{
          'transcript': <String, Object?>{'text': 'تبدأ الظاهرة عند تسخين الغاز.'},
        }),
        _block('table-1', 'table', <String, Object?>{
          'header_rows': <Object?>[
            <Object?>[<String, Object?>{'text': 'العنصر'}],
          ],
          'rows': <Object?>[
            <String, Object?>{
              'cells': <Object?>[<String, Object?>{'text': 'الحديد'}],
            },
          ],
        }),
      ], heading: 'وسائل العرض'),
    ]);

    expect(searchLesson(lesson, 'الشمال'), hasLength(1));
    expect(searchLesson(lesson, 'الحرب العالمية'), hasLength(greaterThanOrEqualTo(1)));
    expect(searchLesson(lesson, 'وقف القتال'), hasLength(1));
    expect(searchLesson(lesson, 'تسخين'), hasLength(1));
    expect(searchLesson(lesson, 'الحديد'), hasLength(1));
    expect(searchLesson(lesson, 'الصلح'), hasLength(1));
  });

  test('a section heading and a matching block both appear, and empty queries are ignored', () {
    final Lesson lesson = _lesson(parts: <LessonPart>[
      _part('law', 'explanation', <StudyBlock>[
        _block('law-text', 'text', <String, Object?>{
          'text': <String, Object?>{'text': 'قانون السرعة: المسافة على الزمن.'},
        }),
      ], heading: 'قانون السرعة'),
    ]);

    expect(searchLesson(lesson, '   '), isEmpty);
    final List<LessonSearchHit> hits = searchLesson(lesson, 'قانون');
    expect(hits, hasLength(2));
    expect(hits.first.blockId, isEmpty);
    expect(hits.last.blockId, 'law-text');
    expect(hits.last.partTitle, 'قانون السرعة');
  });

  test('a lesson without sections searches its plain text', () {
    final Lesson lesson = _lesson(content: 'الخلية وحدة بناء الكائن الحي.');
    final List<LessonSearchHit> hits = searchLesson(lesson, 'الخلية');
    expect(hits, hasLength(1));
    expect(hits.first.partId, isEmpty);
    expect(hits.first.snippet, contains('الخلية'));
  });

  test('results are capped so a broad query stays bounded', () {
    final List<StudyBlock> blocks = <StudyBlock>[
      for (int index = 0; index < lessonSearchMaxHits + 10; index += 1)
        _block('block-$index', 'text', <String, Object?>{
          'text': <String, Object?>{'text': 'الطاقة تتحول ولا تفنى.'},
        }),
    ];
    final Lesson lesson = _lesson(parts: <LessonPart>[
      _part('energy', 'explanation', blocks, heading: 'الطاقة'),
    ]);
    expect(searchLesson(lesson, 'الطاقة'), hasLength(lessonSearchMaxHits));
  });
}
