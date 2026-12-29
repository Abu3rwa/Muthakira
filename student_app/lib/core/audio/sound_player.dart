/// Asset-backed cue playback. The interface keeps tests off the platform
/// channel and lets the controller swap in a silent player.
library;

import 'package:audioplayers/audioplayers.dart';

import 'sound_cues.dart';

abstract interface class SoundPlayer {
  Future<void> play(SoundCue cue);
  Future<void> dispose();
}

/// One preloaded, low-latency player per cue.
///
/// Sound is decorative: a device that refuses playback must never delay or
/// fail the answer that triggered it, so every failure stops inside this class.
class AssetSoundPlayer implements SoundPlayer {
  AssetSoundPlayer() {
    _ready = _prepare();
  }

  static const Map<SoundCue, String> _sources = <SoundCue, String>{
    SoundCue.correct: 'audio/sfx/answer_correct.wav',
    SoundCue.incorrect: 'audio/sfx/answer_incorrect.wav',
    SoundCue.sent: 'audio/sfx/answer_sent.wav',
    SoundCue.complete: 'audio/sfx/session_complete.wav',
  };

  /// Respects the device's silent mode and never interrupts other audio the
  /// student is already playing.
  static final AudioContext _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notificationRingtone,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const <AVAudioSessionOptions>{},
    ),
  );

  final Map<SoundCue, AudioPlayer> _players = <SoundCue, AudioPlayer>{};
  late final Future<void> _ready;
  bool _disposed = false;

  Future<void> _prepare() async {
    for (final MapEntry<SoundCue, String> entry in _sources.entries) {
      final AudioPlayer player = AudioPlayer();
      _players[entry.key] = player;
      try {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setAudioContext(_context);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(0.75);
        await player.setSource(AssetSource(entry.value));
      } on Object {
        // An unsupported asset leaves this cue silent; the others still load.
      }
      if (_disposed) {
        await player.dispose();
        return;
      }
    }
  }

  @override
  Future<void> play(SoundCue cue) async {
    if (_disposed) return;
    try {
      await _ready;
      final AudioPlayer? player = _players[cue];
      if (player == null || _disposed) return;
      // SoundPool only replays a finished stream after stop(); this works for
      // the first play too.
      await player.stop();
      await player.resume();
    } on Object {
      // Never surface a playback failure into the answering flow.
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final AudioPlayer player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
