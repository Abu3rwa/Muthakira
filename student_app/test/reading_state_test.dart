import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_app/core/storage/prefs_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a reading location keeps its section, ratio and revision', () async {
    final PrefsStore prefs = await PrefsStore.open();
    expect(prefs.stateFor('lesson-1'), isNull);

    await prefs.saveReadingLocation(
      'lesson-1',
      const ReadingAnchor(
        partId: 'part-2',
        blockId: 'block-9',
        ratio: 0.42,
        revision: 7,
        label: 'المقدمة',
      ),
    );

    final PrefsStore reopened = await PrefsStore.open();
    final ReadingState state = reopened.stateFor('lesson-1')!;
    expect(state.location!.partId, 'part-2');
    expect(state.location!.blockId, 'block-9');
    expect(state.location!.ratio, closeTo(0.42, 0.0001));
    expect(state.location!.revision, 7);
    expect(state.location!.label, 'المقدمة');
  });

  test('bookmarks are unique by stable section id and removable alone', () async {
    final PrefsStore prefs = await PrefsStore.open();
    await prefs.addBookmark(
      'lesson-1',
      const ReadingAnchor(partId: 'part-2', label: 'المقدمة'),
    );
    await prefs.addBookmark(
      'lesson-1',
      const ReadingAnchor(partId: 'part-2', label: 'المقدمة'),
    );
    await prefs.addBookmark(
      'lesson-1',
      const ReadingAnchor(partId: 'part-3', label: 'الخاتمة'),
    );

    expect(prefs.stateFor('lesson-1')!.bookmarks, hasLength(2));
    expect(
      prefs.stateFor('lesson-1')!.bookmarkFor('part-2')!.label,
      'المقدمة',
    );

    await prefs.removeBookmark('lesson-1', partId: 'part-2');
    final List<ReadingAnchor> left = prefs.stateFor('lesson-1')!.bookmarks;
    expect(left, hasLength(1));
    expect(left.single.partId, 'part-3');
  });

  test('saving a location does not erase bookmarks', () async {
    final PrefsStore prefs = await PrefsStore.open();
    await prefs.addBookmark(
      'lesson-1',
      const ReadingAnchor(partId: 'part-2', label: 'المقدمة'),
    );
    await prefs.saveReadingLocation(
      'lesson-1',
      const ReadingAnchor(partId: 'part-3', ratio: 0.8, revision: 2),
    );

    final ReadingState state = prefs.stateFor('lesson-1')!;
    expect(state.location!.partId, 'part-3');
    expect(state.bookmarks.single.partId, 'part-2');
  });

  test('lessons keep separate reading state', () async {
    final PrefsStore prefs = await PrefsStore.open();
    await prefs.addBookmark(
      'lesson-1',
      const ReadingAnchor(partId: 'part-a'),
    );
    await prefs.addBookmark(
      'lesson-2',
      const ReadingAnchor(partId: 'part-b'),
    );

    expect(prefs.stateFor('lesson-1')!.bookmarks.single.partId, 'part-a');
    expect(prefs.stateFor('lesson-2')!.bookmarks.single.partId, 'part-b');
    expect(prefs.stateFor('lesson-3'), isNull);
  });
}
