import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:image_picker/image_picker.dart';

class MediaComposer {
  static Future<XFile> compose({
    required XFile source,
    required bool isPhoto,
    required Duration start,
    required Duration end,
    required double sourceVolume,
    required double musicVolume,
    XFile? soundtrack,
  }) async {
    if (end <= start) {
      throw ArgumentError('La durée du média doit être supérieure à zéro.');
    }
    if (isPhoto && soundtrack == null) return source;

    var sourceHasAudio = false;
    if (!isPhoto) {
      final probe = await FFprobeKit.getMediaInformation(source.path);
      final returnCode = await probe.getReturnCode();
      final information = probe.getMediaInformation();
      if (!ReturnCode.isSuccess(returnCode) || information == null) {
        throw Exception('Impossible de lire la vidéo sélectionnée.');
      }
      final durationSeconds = double.tryParse(information.getDuration() ?? '');
      if (durationSeconds == null || durationSeconds <= 0) {
        throw Exception('La durée de la vidéo est inconnue.');
      }
      final sourceDuration = Duration(
        microseconds: (durationSeconds * Duration.microsecondsPerSecond)
            .round(),
      );
      sourceHasAudio = information.getStreams().any(
        (stream) => stream.getType() == 'audio',
      );
      if (start == Duration.zero &&
          end >= sourceDuration &&
          soundtrack == null &&
          sourceVolume >= 1) {
        return source;
      }
    }

    final output = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'kwatajob_${DateTime.now().microsecondsSinceEpoch}.mp4',
    );
    final arguments = buildArguments(
      sourcePath: source.path,
      outputPath: output.path,
      isPhoto: isPhoto,
      sourceHasAudio: sourceHasAudio,
      soundtrackPath: soundtrack?.path,
      start: start,
      end: end,
      sourceVolume: sourceVolume,
      musicVolume: musicVolume,
    );
    final session = await FFmpegKit.executeWithArguments(arguments);
    final returnCode = await session.getReturnCode();
    if (!ReturnCode.isSuccess(returnCode) || !await output.exists()) {
      final logs = await session.getOutput();
      throw Exception(
        'La préparation du média a échoué.'
        '${logs == null || logs.isEmpty ? '' : '\n$logs'}',
      );
    }
    return XFile(output.path);
  }

  static List<String> buildArguments({
    required String sourcePath,
    required String outputPath,
    required bool isPhoto,
    required bool sourceHasAudio,
    required String? soundtrackPath,
    required Duration start,
    required Duration end,
    required double sourceVolume,
    required double musicVolume,
  }) {
    final arguments = <String>['-y'];
    final duration = _seconds(end - start);
    if (isPhoto) {
      arguments.addAll(['-loop', '1', '-framerate', '30', '-i', sourcePath]);
      if (soundtrackPath == null) {
        throw ArgumentError('Une piste audio est nécessaire pour une photo.');
      }
      arguments.addAll([
        '-i',
        soundtrackPath,
        '-t',
        duration,
        '-map',
        '0:v:0',
        '-map',
        '1:a:0',
        '-af',
        'volume=${_number(musicVolume)}',
      ]);
    } else {
      arguments.addAll([
        '-ss',
        _seconds(start),
        '-i',
        sourcePath,
        '-t',
        duration,
      ]);
      if (soundtrackPath != null) {
        arguments.addAll(['-i', soundtrackPath]);
        if (sourceHasAudio) {
          arguments.addAll([
            '-filter_complex',
            '[0:a:0]volume=${_number(sourceVolume)}[original];'
                '[1:a:0]volume=${_number(musicVolume)}[music];'
                '[original][music]amix=inputs=2:duration=first:dropout_transition=0[audio]',
            '-map',
            '0:v:0',
            '-map',
            '[audio]',
          ]);
        } else {
          arguments.addAll([
            '-map',
            '0:v:0',
            '-map',
            '1:a:0',
            '-af',
            'volume=${_number(musicVolume)}',
          ]);
        }
      } else if (sourceHasAudio) {
        arguments.addAll([
          '-map',
          '0:v:0',
          '-map',
          '0:a:0',
          '-af',
          'volume=${_number(sourceVolume)}',
        ]);
      } else {
        arguments.addAll(['-map', '0:v:0', '-an']);
      }
    }

    arguments.addAll([
      '-vf',
      'scale=trunc(iw/2)*2:trunc(ih/2)*2',
      '-c:v',
      'mpeg4',
      '-q:v',
      '4',
      '-pix_fmt',
      'yuv420p',
    ]);
    if (!(arguments.contains('-an'))) {
      arguments.addAll(['-c:a', 'aac', '-b:a', '192k']);
    }
    arguments.addAll(['-movflags', '+faststart', outputPath]);
    return arguments;
  }

  static String _seconds(Duration duration) =>
      (duration.inMicroseconds / Duration.microsecondsPerSecond)
          .toStringAsFixed(3);

  static String _number(double value) => value.clamp(0, 1).toStringAsFixed(2);
}
