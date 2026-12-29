import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_app/core/audio/sound_controller.dart';
import 'package:student_app/core/audio/sound_cues.dart';
import 'package:student_app/core/audio/sound_player.dart';
import 'package:student_app/core/storage/prefs_store.dart';

class _FakePlayer implements SoundPlayer {
  final List<SoundCue> played = <SoundCue>[];

  @override
  Future<void> play(SoundCue cue) async => played.add(cue);

  @override
  Future<void> dispose() async {}
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a saved open answer never sounds like a verdict', () {
    expect(cueForAnswer(true), SoundCue.correct);
    expect(cueForAnswer(false), SoundCue.incorrect);
    expect(cueForAnswer(null), SoundCue.sent);
  });

  test('every cue ships as a real WAV in the bundle', () async {
    for (final String name in <String>[
      'answer_correct',
      'answer_incorrect',
      'answer_sent',
      'session_complete',
    ]) {
      final ByteData data = await rootBundle.load('assets/audio/sfx/$name.wav');
      expect(data.lengthInBytes, greaterThan(10000), reason: name);
      final String header = String.fromCharCodes(
        data.buffer.asUint8List(0, 12),
      );
      expect(header.substring(0, 4), 'RIFF', reason: name);
      expect(header.substring(8, 12), 'WAVE', reason: name);
    }
  });

  test('answers and completion reach the player while sound is on', () async {
    final _FakePlayer player = _FakePlayer();
    final SoundController sound = SoundController(
      prefs: await PrefsStore.open(),
      player: player,
    );
    expect(sound.enabled, isTrue);

    sound.playAnswer(true);
    sound.playAnswer(false);
    sound.playAnswer(null);
    sound.playComplete();
    await _flush();

    expect(player.played, <SoundCue>[
      SoundCue.correct,
      SoundCue.incorrect,
      SoundCue.sent,
      SoundCue.complete,
    ]);
  });

  test('a muted controller never reaches the player', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'settings.sound_effects': false,
    });
    final _FakePlayer player = _FakePlayer();
    final SoundController sound = SoundController(
      prefs: await PrefsStore.open(),
      player: player,
    );
    expect(sound.enabled, isFalse);

    sound.playAnswer(true);
    sound.playComplete();
    await _flush();

    expect(player.played, isEmpty);
  });

  test('turning sound on previews one cue and persists the choice', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'settings.sound_effects': false,
    });
    final PrefsStore prefs = await PrefsStore.open();
    final _FakePlayer player = _FakePlayer();
    final SoundController sound = SoundController(prefs: prefs, player: player);
    int notified = 0;
    sound.addListener(() => notified += 1);

    await sound.setEnabled(true);
    expect(sound.enabled, isTrue);
    expect(prefs.soundEnabled, isTrue);
    expect(notified, 1);
    expect(player.played, <SoundCue>[SoundCue.sent]);

    sound.playAnswer(true);
    await _flush();
    expect(player.played.last, SoundCue.correct);
  });

  test('turning sound off persists it and silences the next answer', () async {
    final PrefsStore prefs = await PrefsStore.open();
    final _FakePlayer player = _FakePlayer();
    final SoundController sound = SoundController(prefs: prefs, player: player);

    await sound.setEnabled(false);
    expect(prefs.soundEnabled, isFalse);
    expect(player.played, isEmpty);

    sound.playAnswer(false);
    await _flush();
    expect(player.played, isEmpty);
  });
}
