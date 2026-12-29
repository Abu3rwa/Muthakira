/// Owns the persisted sound switch and routes cues to the player.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../storage/prefs_store.dart';
import 'sound_cues.dart';
import 'sound_player.dart';

class SoundController extends ChangeNotifier {
  SoundController({required PrefsStore prefs, SoundPlayer? player})
    : _prefs = prefs,
      _player = player ?? AssetSoundPlayer(),
      _enabled = prefs.soundEnabled;

  final PrefsStore _prefs;
  final SoundPlayer _player;
  bool _enabled;
  bool _disposed = false;

  bool get enabled => _enabled;

  /// `correct` is null while an open answer is saved unmarked, which gets the
  /// neutral cue instead of a verdict.
  void playAnswer(bool? correct) {
    if (!_enabled) return;
    unawaited(_player.play(cueForAnswer(correct)));
  }

  void playComplete() {
    if (!_enabled) return;
    unawaited(_player.play(SoundCue.complete));
  }

  /// Switching sound on previews the quietest cue, so the switch proves itself
  /// without needing a practice session.
  Future<void> setEnabled(bool value) async {
    if (value == _enabled) return;
    _enabled = value;
    await _prefs.setSoundEnabled(value);
    if (value) unawaited(_player.play(SoundCue.sent));
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_player.dispose());
    super.dispose();
  }
}
