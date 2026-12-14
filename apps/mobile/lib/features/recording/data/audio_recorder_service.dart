import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/constants/plan_limits.dart';
import '../../../core/database/app_database.dart';

enum RecorderPhase { idle, recording, paused, stopped }

/// Thin, testable abstraction over the platform recorder.
abstract class AudioRecorderService {
  Future<bool> hasPermission({bool request = true});
  Future<String> start();
  Future<void> pause();
  Future<void> resume();
  Future<String?> stop();
  Future<void> cancel();

  /// Normalized amplitude 0..1 sampled every ~60 ms.
  Stream<double> amplitude();

  /// Emits the recorder phase, including OS-driven pauses (phone calls,
  /// Siri, other apps taking audio focus).
  Stream<RecorderPhase> phases();
  Future<void> dispose();
}

final audioRecorderServiceProvider = Provider<AudioRecorderService>((ref) {
  final s = PlatformAudioRecorderService();
  ref.onDispose(s.dispose);
  return s;
});

class PlatformAudioRecorderService implements AudioRecorderService {
  final _recorder = AudioRecorder();
  String? _path;

  /// AAC-LC mono 16 kHz @ 32 kbps ≈ 240 KB/min: small uploads, good speech
  /// quality, and natively supported by Whisper-class transcription APIs.
  static const config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 32000,
    sampleRate: 16000,
    numChannels: 1,
    autoGain: true,
    noiseSuppress: true,
    echoCancel: true,
    audioInterruption: AudioInterruptionMode.pause,
  );

  @override
  Future<bool> hasPermission({bool request = true}) =>
      _recorder.hasPermission(request: request);

  @override
  Future<String> start() async {
    final dir = await getApplicationSupportDirectory();
    final audioDir = Directory(p.join(dir.path, 'captures'));
    if (!await audioDir.exists()) await audioDir.create(recursive: true);
    _path = p.join(audioDir.path, '${newId()}.m4a');
    await _recorder.start(config, path: _path!);
    return _path!;
  }

  @override
  Future<void> pause() => _recorder.pause();

  @override
  Future<void> resume() => _recorder.resume();

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() async {
    await _recorder.cancel();
    final path = _path;
    if (path != null) {
      final f = File(path);
      if (await f.exists()) await f.delete();
    }
  }

  @override
  Stream<double> amplitude() => _recorder
      .onAmplitudeChanged(
        const Duration(milliseconds: AppConstants.amplitudeSampleMs),
      )
      .map((a) => normalizeDb(a.current));

  @override
  Stream<RecorderPhase> phases() => _recorder.onStateChanged().map(
    (s) => switch (s) {
      RecordState.record => RecorderPhase.recording,
      RecordState.pause => RecorderPhase.paused,
      RecordState.stop => RecorderPhase.stopped,
    },
  );

  @override
  Future<void> dispose() => _recorder.dispose();

  /// Maps dBFS (-60..0) to 0..1 with a soft floor for silence.
  static double normalizeDb(double db) {
    if (db.isNaN || db.isInfinite) return 0;
    const floor = -50.0;
    final v = ((db - floor) / -floor).clamp(0.0, 1.0);
    return v * v; // perceptual curve: quiet room ≈ flat line
  }
}
