import 'package:flutter_test/flutter_test.dart';
import 'package:kwatajob/services/media_composer.dart';

void main() {
  group('MediaComposer.buildArguments', () {
    test('creates a video with music from a photo', () {
      final arguments = MediaComposer.buildArguments(
        sourcePath: 'photo.jpg',
        outputPath: 'output.mp4',
        isPhoto: true,
        sourceHasAudio: false,
        soundtrackPath: 'music.mp3',
        start: Duration.zero,
        end: const Duration(seconds: 8),
        sourceVolume: 1,
        musicVolume: 0.5,
      );

      expect(arguments, containsAllInOrder(['-loop', '1', '-framerate', '30']));
      expect(
        arguments,
        containsAllInOrder(['-i', 'photo.jpg', '-i', 'music.mp3']),
      );
      expect(arguments, containsAllInOrder(['-map', '0:v:0', '-map', '1:a:0']));
      expect(arguments, contains('-t'));
      expect(arguments, contains('8.000'));
    });

    test('mixes music with the original video audio', () {
      final arguments = MediaComposer.buildArguments(
        sourcePath: 'video.mp4',
        outputPath: 'output.mp4',
        isPhoto: false,
        sourceHasAudio: true,
        soundtrackPath: 'music.mp3',
        start: const Duration(seconds: 4),
        end: const Duration(seconds: 24),
        sourceVolume: 0.25,
        musicVolume: 0.75,
      );

      expect(arguments, contains('-filter_complex'));
      expect(arguments.join(' '), contains('volume=0.25'));
      expect(arguments.join(' '), contains('volume=0.75'));
      expect(arguments.join(' '), contains('amix=inputs=2'));
      expect(
        arguments,
        containsAllInOrder(['-ss', '4.000', '-i', 'video.mp4']),
      );
    });

    test('keeps a soundtrack when the source video has no audio', () {
      final arguments = MediaComposer.buildArguments(
        sourcePath: 'silent.mp4',
        outputPath: 'output.mp4',
        isPhoto: false,
        sourceHasAudio: false,
        soundtrackPath: 'music.mp3',
        start: Duration.zero,
        end: const Duration(seconds: 10),
        sourceVolume: 1,
        musicVolume: 1,
      );

      expect(arguments, containsAllInOrder(['-map', '0:v:0', '-map', '1:a:0']));
      expect(arguments, isNot(contains('-filter_complex')));
      expect(arguments, isNot(contains('-an')));
    });

    test('does not include audio for a muted silent video', () {
      final arguments = MediaComposer.buildArguments(
        sourcePath: 'silent.mp4',
        outputPath: 'output.mp4',
        isPhoto: false,
        sourceHasAudio: false,
        soundtrackPath: null,
        start: Duration.zero,
        end: const Duration(seconds: 10),
        sourceVolume: 0,
        musicVolume: 1,
      );

      expect(arguments, contains('-an'));
      expect(arguments, isNot(contains('-c:a')));
    });
  });
}
