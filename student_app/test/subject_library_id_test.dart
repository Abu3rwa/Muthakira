import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';

Subject _subject({required String id, required String portableId}) => Subject(
  id: id,
  portableId: portableId,
  name: 'التاريخ',
  classLevel: '3',
  language: 'ar',
  iconKey: 'book',
  color: 0xFF000000,
  createdAt: DateTime.utc(2026, 12, 3),
  updatedAt: DateTime.utc(2026, 12, 3),
);

void main() {
  test('a synced subject exposes the platform id, not the local row id', () {
    final Subject subject = _subject(
      id: 'local-row-7',
      portableId: 'srv:65f1c2a9b4e8d7c6a5b4c3d2',
    );
    expect(subject.librarySubjectId, '65f1c2a9b4e8d7c6a5b4c3d2');
  });

  test("a student's own subject has no platform id", () {
    final Subject subject = _subject(id: 'local-row-8', portableId: 'abc-123');
    expect(subject.librarySubjectId, isNull);
  });
}
