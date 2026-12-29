import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../services/media_composer.dart';

class MediaEditResult {
  const MediaEditResult({required this.media, required this.type});

  final XFile media;
  final String type;
}

class MediaEditorPage extends StatefulWidget {
  const MediaEditorPage({
    required this.source,
    required this.isPhoto,
    this.maxDuration = const Duration(minutes: 1),
    super.key,
  });

  final XFile source;
  final bool isPhoto;
  final Duration maxDuration;

  @override
  State<MediaEditorPage> createState() => _MediaEditorPageState();
}

class _MediaEditorPageState extends State<MediaEditorPage> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  VideoPlayerController? _videoController;
  XFile? _soundtrack;
  Duration _start = Duration.zero;
  Duration _end = const Duration(seconds: 5);
  double _sourceVolume = 1;
  double _musicVolume = 1;
  bool _loading = false;
  bool _musicPlaying = false;

  @override
  void initState() {
    super.initState();
    if (widget.isPhoto) {
      return;
    }
    _videoController = VideoPlayerController.file(File(widget.source.path))
      ..initialize().then((_) {
        if (!mounted) return;
        final maxEnd =
            _videoController!.value.duration < widget.maxDuration
            ? _videoController!.value.duration
            : widget.maxDuration;
        setState(() => _end = maxEnd);
        _videoController!.setLooping(true);
      });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _pickSoundtrack() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    final path = result?.files.single.path;
    if (path == null) return;
    await _audioPlayer.setFilePath(path);
    if (!mounted) return;
    setState(() {
      _soundtrack = XFile(path);
      _musicPlaying = false;
    });
  }

  Future<void> _toggleMusicPreview() async {
    if (_soundtrack == null) return;
    if (_musicPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.setVolume(_musicVolume);
      await _audioPlayer.seek(Duration.zero);
      await _audioPlayer.play();
    }
    if (mounted) setState(() => _musicPlaying = !_musicPlaying);
  }

  void _changeRange(RangeValues values, double sourceMaxSeconds) {
    var start = values.start;
    var end = values.end;
    final maxSelectionSeconds = widget.maxDuration.inSeconds.toDouble();
    if (end - start > maxSelectionSeconds) {
      if (start != _start.inMilliseconds / 1000) {
        end = start + maxSelectionSeconds;
      } else {
        start = end - maxSelectionSeconds;
      }
    }
    if (end - start < 1) {
      if (start != _start.inMilliseconds / 1000) {
        end = start + 1;
      } else {
        start = end - 1;
      }
    }
    start = start.clamp(0, sourceMaxSeconds - 1);
    end = end.clamp(start + 1, sourceMaxSeconds);
    setState(() {
      _start = Duration(milliseconds: (start * 1000).round());
      _end = Duration(milliseconds: (end * 1000).round());
    });
    _videoController?.seekTo(_start);
  }

  Future<void> _useMedia() async {
    if (!widget.isPhoto && !(_videoController?.value.isInitialized ?? false)) {
      return;
    }
    setState(() => _loading = true);
    try {
      final sourceDuration = widget.isPhoto
          ? _end
          : _videoController!.value.duration;
      final end = widget.isPhoto
          ? _end
          : _end > sourceDuration
          ? sourceDuration
          : _end;
      final media = await MediaComposer.compose(
        source: widget.source,
        isPhoto: widget.isPhoto,
        start: widget.isPhoto ? Duration.zero : _start,
        end: end,
        sourceVolume: _sourceVolume,
        musicVolume: _musicVolume,
        soundtrack: _soundtrack,
      );
      if (!mounted) return;
      Navigator.pop(
        context,
        MediaEditResult(
          media: media,
          type: widget.isPhoto && _soundtrack == null ? 'PHOTO' : 'VIDEO',
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = _videoController;
    final durationSeconds = video?.value.duration.inMilliseconds ?? 0;
    final maxSeconds = durationSeconds > 0 ? durationSeconds / 1000 : 1.0;
    final rangeMax = widget.isPhoto
        ? 60.0
        : maxSeconds < 1
        ? 1.0
        : maxSeconds;
    final startSeconds = (_start.inMilliseconds / 1000)
        .clamp(0, rangeMax - 1)
        .toDouble();
    final endSeconds = (_end.inMilliseconds / 1000)
        .clamp(startSeconds + 1, rangeMax)
        .toDouble();
    final videoIsPlaying = video?.value.isPlaying ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Préparer le média')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.isPhoto)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(widget.source.path),
                  height: 300,
                  fit: BoxFit.contain,
                ),
              )
            else if (video?.value.isInitialized ?? false)
              AspectRatio(
                aspectRatio: video!.value.aspectRatio,
                child: VideoPlayer(video),
              )
            else
              const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              ),
            if (!widget.isPhoto && (video?.value.isInitialized ?? false))
              Center(
                child: IconButton.filledTonal(
                  onPressed: () async {
                    final player = video!;
                    if (player.value.isPlaying) {
                      await player.pause();
                    } else {
                      await player.seekTo(_start);
                      await player.play();
                    }
                    if (mounted) setState(() {});
                  },
                  icon: Icon(videoIsPlaying ? Icons.pause : Icons.play_arrow),
                ),
              ),
            const SizedBox(height: 18),
            Text(
              widget.isPhoto
                  ? 'Durée de la photo'
                  : 'Découpage (maximum ${widget.maxDuration.inMinutes} '
                        '${widget.maxDuration.inMinutes == 1 ? 'minute' : 'minutes'})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (widget.isPhoto)
              Slider(
                value: endSeconds,
                min: 1,
                max: rangeMax,
                divisions: rangeMax.round() - 1,
                label: '${endSeconds.toStringAsFixed(0)} s',
                onChanged: (value) =>
                    setState(() => _end = Duration(seconds: value.round())),
              )
            else
              RangeSlider(
                values: RangeValues(startSeconds, endSeconds),
                min: 0,
                max: rangeMax,
                divisions: rangeMax.ceil().clamp(1, 1000).toInt(),
                labels: RangeLabels(
                  '${startSeconds.toStringAsFixed(1)} s',
                  '${endSeconds.toStringAsFixed(1)} s',
                ),
                onChanged: (values) => _changeRange(values, rangeMax),
              ),
            OutlinedButton.icon(
              onPressed: _loading ? null : _pickSoundtrack,
              icon: const Icon(Icons.music_note),
              label: Text(
                _soundtrack?.name ?? 'Ajouter une musique ou un audio',
              ),
            ),
            if (_soundtrack != null) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Piste ajoutée'),
                subtitle: Text(
                  _soundtrack!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  onPressed: _loading
                      ? null
                      : () async {
                          await _audioPlayer.stop();
                          setState(() {
                            _soundtrack = null;
                            _musicPlaying = false;
                          });
                        },
                  icon: const Icon(Icons.close),
                ),
              ),
              _volumeSlider(
                label: 'Volume de la musique',
                value: _musicVolume,
                onChanged: (value) {
                  setState(() => _musicVolume = value);
                  _audioPlayer.setVolume(value);
                },
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _toggleMusicPreview,
                  icon: Icon(_musicPlaying ? Icons.pause : Icons.play_arrow),
                  label: Text(
                    _musicPlaying ? 'Arrêter l’écoute' : 'Écouter la musique',
                  ),
                ),
              ),
            ],
            if (!widget.isPhoto)
              _volumeSlider(
                label: 'Volume du son original',
                value: _sourceVolume,
                onChanged: (value) {
                  setState(() => _sourceVolume = value);
                  video?.setVolume(value);
                },
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loading ? null : _useMedia,
              icon: _loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_loading ? 'Préparation…' : 'Utiliser ce média'),
            ),
            if (widget.isPhoto)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Une photo avec musique sera publiée comme une courte vidéo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _volumeSlider({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label : ${(value * 100).round()} %'),
      Slider(value: value, onChanged: onChanged),
    ],
  );
}
