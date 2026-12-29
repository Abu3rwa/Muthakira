/// Audio and video blocks.
///
/// Nothing starts on its own and nothing is fetched implicitly: the player is
/// created only when the student taps play, and only from a file the offline
/// download already verified. The transcript is part of the lesson text, so a
/// missing media file never hides what was said.
library;

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/app_context.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/parse.dart';
import '../../../../shared/widgets/content_text.dart';
import '../../domain/study_blocks.dart';
import '../asset_scope.dart';
import 'study_block_view.dart';
import 'study_figures.dart';

/// One caption line, either from a block's `cues` list or a WebVTT asset.
class MediaCue {
  const MediaCue({required this.start, required this.end, required this.text});

  final Duration start;
  final Duration end;
  final String text;
}

/// Parses the subset of WebVTT the library accepts: optional `WEBVTT` header,
/// blank-line separated cue blocks, `hh:mm:ss.mmm --> hh:mm:ss.mmm` timings and
/// one or more text lines. Styling tags and cue settings are ignored, which
/// keeps the words and nothing else.
List<MediaCue> parseWebVtt(String source) {
  final List<MediaCue> cues = <MediaCue>[];
  final List<String> lines = source.replaceAll('\r\n', '\n').split('\n');
  int index = 0;
  Duration? start;
  Duration? end;
  final List<String> text = <String>[];
  void flush() {
    if (start != null && end != null && text.isNotEmpty) {
      cues.add(MediaCue(start: start!, end: end!, text: text.join(' ')));
    }
    start = null;
    end = null;
    text.clear();
  }

  final RegExp timing = RegExp(
    r'^(?:(\d+):)?(\d{1,2}):(\d{2})[.,](\d{3})\s*-->\s*(?:(\d+):)?(\d{1,2}):(\d{2})[.,](\d{3})',
  );
  for (final String raw in lines) {
    final String line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
      index += 1;
      continue;
    }
    if (index == 0 && line.startsWith('WEBVTT')) {
      index += 1;
      continue;
    }
    final RegExpMatch? match = timing.firstMatch(line.trim());
    if (match != null) {
      flush();
      start = _durationOf(match, 1, 2, 3, 4);
      end = _durationOf(match, 5, 6, 7, 8);
    } else if (start != null) {
      text.add(line.replaceAll(RegExp(r'<[^>]*>'), '').trim());
    }
    index += 1;
  }
  flush();
  return cues;
}

Duration _durationOf(
  RegExpMatch match,
  int hours,
  int minutes,
  int seconds,
  int millis,
) {
  int value(int group) => int.tryParse(match.group(group) ?? '0') ?? 0;
  return Duration(
    hours: value(hours),
    minutes: value(minutes),
    seconds: value(seconds),
    milliseconds: value(millis),
  );
}

String _clock(Duration value) {
  final int minutes = value.inMinutes;
  final int seconds = value.inSeconds.remainder(60);
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class AudioBlockView extends StatefulWidget {
  const AudioBlockView({super.key, required this.data, this.compact = false});

  final Map<String, Object?> data;
  final bool compact;

  @override
  State<AudioBlockView> createState() => _AudioBlockViewState();
}

class _AudioBlockViewState extends State<AudioBlockView>
    with WidgetsBindingObserver {
  AudioPlayer? _player;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<PlayerState>? _stateSub;
  Duration _position = Duration.zero;
  bool _playing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the app should not keep speaking from the background.
    final AudioPlayer? player = _player;
    if (player != null &&
        _playing &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      unawaited(player.pause());
    }
  }

  List<MediaCue> get _cues {
    final List<MediaCue> cues = <MediaCue>[];
    for (final Map<String, Object?> cue in Parse.mapList(widget.data['cues'])) {
      final int start = Parse.integer(cue['start_ms']);
      final int end = Parse.integer(cue['end_ms']);
      final String text = richPlainText(cue['text']).trim();
      if (text.isEmpty) continue;
      cues.add(
        MediaCue(
          start: Duration(milliseconds: start),
          end: Duration(milliseconds: end),
          text: text,
        ),
      );
    }
    return cues;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSub?.cancel();
    _stateSub?.cancel();
    final AudioPlayer? player = _player;
    if (player != null) unawaited(player.dispose());
    super.dispose();
  }

  Future<void> _toggle(File file) async {
    try {
      AudioPlayer? player = _player;
      if (player == null) {
        player = AudioPlayer();
        _player = player;
        _positionSub = player.onPositionChanged.listen((Duration position) {
          if (mounted) setState(() => _position = position);
        });
        _stateSub = player.onPlayerStateChanged.listen((PlayerState state) {
          if (mounted) {
            setState(() => _playing = state == PlayerState.playing);
          }
        });
        await player.play(DeviceFileSource(file.path));
        if (!mounted) return;
        setState(() => _playing = true);
        return;
      }
      if (_playing) {
        await player.pause();
      } else {
        await player.resume();
      }
      if (mounted) setState(() => _playing = !_playing);
    } on Object {
      if (mounted) {
        setState(() {
          _playing = false;
          _error = context.l10n.blockMediaOfflineHint;
        });
      }
    }
  }

  Future<void> _seek(Duration position) async {
    final AudioPlayer? player = _player;
    if (player == null) return;
    await player.seek(position);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, Object?> data = widget.data;
    final String assetId = Parse.string(data['asset_id']);
    final File? file = LibraryAssetScope.fileOf(context, assetId);
    final Duration duration = Duration(
      milliseconds: Parse.integer(data['duration_ms']),
    );
    final String title = richPlainText(data['title']).trim();
    final String attribution = Parse.string(data['attribution']).trim();
    final List<MediaCue> cues = _cues;
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    return _MediaFrame(
      label: context.l10n.blockAudioTitle,
      icon: Icons.graphic_eq_rounded,
      compact: widget.compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (title.isNotEmpty) ...<Widget>[
            ContentText(title, style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.xxs),
          ],
          Row(
            children: <Widget>[
              IconButton.filledTonal(
                onPressed: file == null ? null : () => _toggle(file),
                tooltip: _playing
                    ? context.l10n.blockMediaPause
                    : context.l10n.blockMediaPlay,
                icon: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Slider(
                  value: _player == null || duration.inMilliseconds == 0
                      ? 0
                      : _position.inMilliseconds
                            .clamp(0, duration.inMilliseconds)
                            .toDouble(),
                  max: duration.inMilliseconds == 0
                      ? 1
                      : duration.inMilliseconds.toDouble(),
                  onChanged: _player == null
                      ? null
                      : (double value) {
                          unawaited(
                            _seek(Duration(milliseconds: value.round())),
                          );
                        },
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                '${_clock(_player == null ? Duration.zero : _position)} / ${_clock(duration)}',
                textDirection: TextDirection.ltr,
                style: muted,
              ),
            ],
          ),
          if (file == null) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(_error ?? context.l10n.blockMediaOfflineHint, style: muted),
          ],
          if (duration > Duration.zero) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.blockMediaDuration(_clock(duration)),
              style: muted,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          _MediaLabel(context.l10n.blockMediaTranscript),
          RichContentText(data['transcript'], style: muted),
          if (cues.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _MediaLabel(context.l10n.blockMediaCues),
            for (final MediaCue cue in cues)
              InkWell(
                onTap: _player == null ? null : () => _seek(cue.start),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        _clock(cue.start),
                        textDirection: TextDirection.ltr,
                        style: muted?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(cue.text, style: muted)),
                    ],
                  ),
                ),
              ),
          ],
          if (attribution.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(context.l10n.blockMediaAttribution(attribution), style: muted),
          ],
        ],
      ),
    );
  }
}

class VideoBlockView extends StatefulWidget {
  const VideoBlockView({super.key, required this.data, this.compact = false});

  final Map<String, Object?> data;
  final bool compact;

  @override
  State<VideoBlockView> createState() => _VideoBlockViewState();
}

class _VideoBlockViewState extends State<VideoBlockView>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  List<MediaCue> _captions = const <MediaCue>[];
  bool _loading = false;
  String? _error;
  MediaCue? _activeCue;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final VideoPlayerController? controller = _controller;
    if (controller != null &&
        controller.value.isPlaying &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      unawaited(controller.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final VideoPlayerController? controller = _controller;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  Future<void> _start(File file) async {
    if (_loading || _controller != null) {
      final VideoPlayerController? current = _controller;
      if (current == null) return;
      if (current.value.isPlaying) {
        await current.pause();
      } else {
        await current.play();
      }
      if (mounted) setState(() {});
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final VideoPlayerController controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(false);
      controller.addListener(_syncCue);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _loading = false;
      });
      final String captionsId = Parse.string(widget.data['captions_asset_id']);
      final File? captions = captionsId.isEmpty
          ? null
          : LibraryAssetScope.fileOf(context, captionsId);
      if (captions != null) {
        final List<MediaCue> parsed = parseWebVtt(
          await captions.readAsString(),
        );
        if (mounted) setState(() => _captions = parsed);
      }
    } on Object {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = context.l10n.blockMediaOfflineHint;
        });
      }
    }
  }

  void _syncCue() {
    final VideoPlayerController? controller = _controller;
    if (controller == null || !mounted) return;
    final Duration position = controller.value.position;
    MediaCue? active;
    for (final MediaCue cue in _captions) {
      if (position >= cue.start && position < cue.end) {
        active = cue;
        break;
      }
    }
    if (active != _activeCue) setState(() => _activeCue = active);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, Object?> data = widget.data;
    final String assetId = Parse.string(data['asset_id']);
    final String posterId = Parse.string(data['poster_asset_id']);
    final String captionsId = Parse.string(data['captions_asset_id']);
    final File? file = LibraryAssetScope.fileOf(context, assetId);
    final String title = richPlainText(data['title']).trim();
    final String attribution = Parse.string(data['attribution']).trim();
    final bool hasCaptions = captionsId.isNotEmpty;
    final VideoPlayerController? controller = _controller;
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final Widget surface = controller != null && controller.value.isInitialized
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AspectRatio(
                aspectRatio: controller.value.aspectRatio == 0
                    ? 16 / 9
                    : controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (BuildContext context, VideoPlayerValue value, Widget? _) {
                  return Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: file == null ? null : () => _start(file),
                        tooltip: value.isPlaying
                            ? context.l10n.blockMediaPause
                            : context.l10n.blockMediaPlay,
                        icon: Icon(
                          value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      Expanded(
                        child: VideoProgressIndicator(
                          controller,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                        ),
                      ),
                      Text(
                        '${_clock(value.position)} / ${_clock(value.duration)}',
                        textDirection: TextDirection.ltr,
                        style: muted,
                      ),
                    ],
                  );
                },
              ),
              if (_activeCue != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: Text(
                    _activeCue!.text,
                    textAlign: TextAlign.center,
                    style: context.text.titleSmall,
                  ),
                ),
            ],
          )
        : Stack(
            alignment: Alignment.center,
            children: <Widget>[
              FigureAssetBox(
                assetId: posterId,
                label: context.l10n.blockVideoTitle,
                compact: widget.compact,
              ),
              // The poster is descriptive, not interactive: the play button is
              // the only control, so no player starts from a scroll gesture.
              Positioned(
                bottom: AppSpacing.xs,
                child: IconButton.filled(
                  onPressed: file == null || _loading
                      ? null
                      : () => _start(file),
                  tooltip: context.l10n.blockMediaPlay,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                ),
              ),
            ],
          );
    return _MediaFrame(
      label: context.l10n.blockVideoTitle,
      icon: Icons.ondemand_video_outlined,
      compact: widget.compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (title.isNotEmpty) ...<Widget>[
            ContentText(title, style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.xxs),
          ],
          surface,
          if (file == null) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(_error ?? context.l10n.blockMediaOfflineHint, style: muted),
          ],
          if (hasCaptions) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _MediaLabel(context.l10n.blockMediaCaptions),
            if (_captions.isEmpty)
              Text(context.l10n.blockMediaCaptionsMissing, style: muted)
            else
              for (final MediaCue cue in _captions)
                InkWell(
                  onTap: controller == null
                      ? null
                      : () => controller.seekTo(cue.start),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _clock(cue.start),
                          textDirection: TextDirection.ltr,
                          style: muted?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(child: Text(cue.text, style: muted)),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: AppSpacing.xs),
          _MediaLabel(context.l10n.blockMediaTranscript),
          RichContentText(data['transcript'], style: muted),
          if (attribution.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(context.l10n.blockMediaAttribution(attribution), style: muted),
          ],
        ],
      ),
    );
  }
}

class _MediaFrame extends StatelessWidget {
  const _MediaFrame({
    required this.label,
    required this.icon,
    required this.child,
    required this.compact,
  });

  final String label;
  final IconData icon;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: context.scheme.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          child,
        ],
      ),
    );
  }
}

class _MediaLabel extends StatelessWidget {
  const _MediaLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.text.labelSmall?.copyWith(
        color: context.scheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
