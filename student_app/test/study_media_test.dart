import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/subjects/data/library_downloads.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_downloads.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';
import 'package:student_app/features/subjects/presentation/asset_scope.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_block_view.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_figures.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_media.dart';
import 'package:video_player/video_player.dart';

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);

// 1x1 transparent PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

StudyBlock _block(String type, Map<String, Object?> data) =>
    StudyBlock(id: 'block-1', type: type, data: data);

Widget _app(Widget child, {double width = 420, LibraryDownloads? downloads}) {
  final Widget body = MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('ar'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SizedBox(
        width: width,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: child,
        ),
      ),
    ),
  );
  if (downloads == null) return body;
  return LibraryAssetScope(downloads: downloads, child: body);
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 420,
  LibraryDownloads? downloads,
}) async {
  tester.view.physicalSize = Size(width, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app(child, width: width, downloads: downloads));
  await tester.pumpAndSettle();
}

class _FakeSource implements StudyDownloadSource {
  _FakeSource(this.bodies, {required this.manifest});

  final Map<String, Uint8List> bodies;
  final LibraryDownloadManifest manifest;

  @override
  Future<LibraryDownloadManifest> fetchManifest(String subjectId) async =>
      manifest;

  @override
  Future<Uint8List> readAsset(String assetId, {int start = 0, int? end}) async {
    final Uint8List body = bodies[assetId]!;
    return Uint8List.sublistView(body, start, body.length);
  }
}

Future<LibraryDownloads> _downloadsWith(
  Directory root,
  Map<String, Uint8List> bodies, {
  String subjectId = 'subject-1',
}) async {
  final StudyDatabase database = StudyDatabase(NativeDatabase.memory());
  addTearDown(database.close);
  final StudyAccess access = StudyAccess()..signIn(_owner);
  final _FakeSource source = _FakeSource(
    bodies,
    manifest: LibraryDownloadManifest(
      subjectId: subjectId,
      releaseId: 'release-1',
      releaseNumber: 1,
      lessonCount: 1,
      assets: <RemoteLibraryAsset>[
        for (final MapEntry<String, Uint8List> entry in bodies.entries)
          RemoteLibraryAsset(
            id: entry.key,
            kind: entry.key.startsWith('img') ? 'image' : 'audio',
            mime: 'application/octet-stream',
            bytes: entry.value.length,
            sha256: sha256.convert(entry.value).toString(),
          ),
      ],
      totalBytes: bodies.values.fold<int>(
        0,
        (int sum, Uint8List body) => sum + body.length,
      ),
    ),
  );
  final LibraryDownloads downloads = LibraryDownloads(
    database: database,
    access: access,
    environmentId: 'test-env',
    root: root,
    source: source,
  );
  await downloads.load();
  await downloads.downloadSubject(subjectId);
  return downloads;
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(StudyBlockView).first));

/// Widget tests run in fake async, so real file work happens inside
/// [WidgetTester.runAsync]; cleanup uses the synchronous API for the same
/// reason.
Future<LibraryDownloads> _prepare(
  WidgetTester tester,
  Map<String, Uint8List> bodies,
) async {
  final LibraryDownloads? downloads = await tester.runAsync(() async {
    final Directory root = await Directory.systemTemp.createTemp('media_w');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    return _downloadsWith(root, bodies);
  });
  return downloads!;
}

void main() {
  group('parseWebVtt', () {
    test('reads cues, optional hours, tags and settings', () {
      final List<MediaCue> cues = parseWebVtt(
        'WEBVTT\n\n'
        '00:01.000 --> 00:03.500 align:start\n'
        '<b>الفقرة الأولى</b>\n\n'
        '01:02:03.250 --> 01:02:05.000\n'
        'الفقرة الثانية\n'
        'تكملة السطر\n',
      );

      expect(cues, hasLength(2));
      expect(cues.first.start, const Duration(seconds: 1));
      expect(cues.first.end, const Duration(milliseconds: 3500));
      expect(cues.first.text, 'الفقرة الأولى');
      expect(
        cues.last.start,
        const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 250),
      );
      expect(cues.last.text, 'الفقرة الثانية تكملة السطر');
    });

    test('ignores blocks without a timing line or text', () {
      expect(parseWebVtt('WEBVTT\n\nملاحظة\n\n'), isEmpty);
      expect(parseWebVtt('00:01.000 --> 00:02.000\n\n'), isEmpty);
    });
  });

  group('audio', () {
    testWidgets('shows the transcript, cues and attribution without a file', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        StudyBlockView(
          _block('audio', <String, Object?>{
            'asset_id': 'audio-1',
            'title': 'نص صوتي',
            'transcript': 'قال المعلم إن الماء أساس الحياة.',
            'duration_ms': 65000,
            'attribution': 'إذاعة السودان',
            'cues': <Map<String, Object?>>[
              <String, Object?>{
                'start_ms': 0,
                'end_ms': 2000,
                'text': 'الفقرة الأولى',
              },
              <String, Object?>{
                'start_ms': 2000,
                'end_ms': 4000,
                'text': 'الفقرة الثانية',
              },
            ],
          }),
        ),
      );
      final AppLocalizations l10n = _l10n(tester);

      expect(find.text(l10n.blockAudioTitle), findsOneWidget);
      expect(find.text('نص صوتي'), findsOneWidget);
      expect(find.text(l10n.blockMediaTranscript), findsOneWidget);
      expect(find.text('قال المعلم إن الماء أساس الحياة.'), findsOneWidget);
      expect(find.text(l10n.blockMediaCues), findsOneWidget);
      expect(find.text('الفقرة الأولى'), findsOneWidget);
      expect(find.text('الفقرة الثانية'), findsOneWidget);
      expect(find.text(l10n.blockMediaDuration('1:05')), findsOneWidget);
      expect(
        find.text(l10n.blockMediaAttribution('إذاعة السودان')),
        findsOneWidget,
      );
      expect(find.text(l10n.blockMediaOfflineHint), findsOneWidget);
      // Nothing to play until the book is downloaded: no player, no autoplay.
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
      // Backgrounding the app is a no-op until there is a player to pause.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a downloaded asset enables the control but never starts it', (
      WidgetTester tester,
    ) async {
      final LibraryDownloads downloads = await _prepare(
        tester,
        <String, Uint8List>{
          'audio-1': Uint8List.fromList(<int>[1, 2, 3, 4]),
        },
      );

      await _pump(
        tester,
        StudyBlockView(
          _block('audio', <String, Object?>{
            'asset_id': 'audio-1',
            'transcript': 'نص قصير.',
          }),
        ),
        downloads: downloads,
      );

      expect(find.text('نص قصير.'), findsOneWidget);
      expect(find.text(_l10n(tester).blockMediaOfflineHint), findsNothing);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('video', () {
    testWidgets(
      'shows the poster, captions state and transcript without a file',
      (WidgetTester tester) async {
        await _pump(
          tester,
          StudyBlockView(
            _block('video', <String, Object?>{
              'asset_id': 'video-1',
              'poster_asset_id': 'img-poster',
              'captions_asset_id': 'captions-1',
              'title': 'رحلة الماء',
              'transcript': 'يتبخر الماء ثم يتكاثف.',
              'duration_ms': 63000,
            }),
          ),
        );
        final AppLocalizations l10n = _l10n(tester);

        expect(find.text(l10n.blockVideoTitle), findsWidgets);
        expect(find.text('رحلة الماء'), findsOneWidget);
        expect(find.text(l10n.blockMediaCaptions), findsOneWidget);
        expect(find.text(l10n.blockMediaCaptionsMissing), findsOneWidget);
        expect(find.text(l10n.blockMediaTranscript), findsOneWidget);
        expect(find.text('يتبخر الماء ثم يتكاثف.'), findsOneWidget);
        expect(find.text(l10n.blockMediaOfflineHint), findsOneWidget);
        // The poster falls back to its explicit described frame.
        expect(find.text('img-poster'), findsOneWidget);
        expect(
          tester.widget<IconButton>(find.byType(IconButton)).onPressed,
          isNull,
        );
        // No VideoPlayer is built before the student presses play.
        expect(find.byType(VideoPlayer), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a downloaded video enables the control and keeps the text', (
      WidgetTester tester,
    ) async {
      final LibraryDownloads downloads = await _prepare(
        tester,
        <String, Uint8List>{
          'video-1': Uint8List.fromList(<int>[9, 9, 9]),
          'captions-1': Uint8List.fromList(
            utf8.encode('WEBVTT\n\n00:01.000 --> 00:03.000\nالفقرة الأولى\n'),
          ),
        },
      );

      await _pump(
        tester,
        StudyBlockView(
          _block('video', <String, Object?>{
            'asset_id': 'video-1',
            'captions_asset_id': 'captions-1',
            'transcript': 'نص الفيديو.',
          }),
        ),
        downloads: downloads,
      );

      expect(find.text('نص الفيديو.'), findsOneWidget);
      expect(find.byType(VideoPlayer), findsNothing);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('downloaded figures', () {
    testWidgets('a downloaded image replaces the unavailable frame', (
      WidgetTester tester,
    ) async {
      final LibraryDownloads downloads = await _prepare(
        tester,
        <String, Uint8List>{'img-a': _png},
      );

      await _pump(
        tester,
        const FigureAssetBox(assetId: 'img-a', label: 'صورة'),
        downloads: downloads,
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('img-a'), findsNothing);
    });

    testWidgets('without a download the explicit frame keeps the asset id', (
      WidgetTester tester,
    ) async {
      final LibraryDownloads downloads = await _prepare(
        tester,
        <String, Uint8List>{'img-a': _png},
      );

      await _pump(
        tester,
        const FigureAssetBox(assetId: 'img-b', label: 'صورة'),
        downloads: downloads,
      );

      expect(find.byType(Image), findsNothing);
      expect(find.text('img-b'), findsOneWidget);
    });
  });
}
