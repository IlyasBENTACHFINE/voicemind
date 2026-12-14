import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:voicemind/features/transcription/data/model_store.dart';
import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';
import 'package:voicemind/features/transcription/data/pcm_audio.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

/// Stand-in for whisper.cpp in unit tests. Records what it was asked and
/// returns a fixed result. The real engine is covered by
/// test/native/offline_whisper_native_test.dart.
class FakeWhisperEngine implements WhisperEngine {
  String text = 'Remind me to call Sarah tomorrow at 5 pm. Buy milk and eggs.';
  Object? error;
  final calls = <Map<String, Object?>>[];
  int releases = 0;

  @override
  Future<String> transcribe({
    required String audioPath,
    required String modelPath,
    required String language,
    bool translate = false,
    String? initialPrompt,
    required int threads,
    void Function(int percent)? onProgress,
  }) async {
    calls.add({
      'translate': translate,
      'audio': audioPath,
      'model': modelPath,
      'language': language,
      'prompt': initialPrompt,
      'threads': threads,
      'audioBytes': File(audioPath).lengthSync(),
    });
    onProgress?.call(50);
    onProgress?.call(100);
    if (error != null) throw error!;
    return text;
  }

  @override
  Future<void> release() async => releases++;
}

/// Tiny "model" payloads so download/verify logic runs on real files.
final fakeModelBytes = {
  WhisperModelSpec.tiny: Uint8List.fromList(
    List.generate(300000, (i) => (i * 31) & 0xff),
  ),
  WhisperModelSpec.base: Uint8List.fromList(
    List.generate(120000, (i) => (i * 7 + 3) & 0xff),
  ),
  WhisperModelSpec.small: Uint8List.fromList(
    List.generate(150000, (i) => (i * 13 + 5) & 0xff),
  ),
};

ModelSource fakeSource(WhisperModelSpec m, {Uri? base}) {
  final b = fakeModelBytes[m]!;
  return ModelSource(
    (base ?? Uri.parse('http://127.0.0.1:9')).resolve('/${m.fileName}'),
    b.length,
    sha256.convert(b).toString(),
  );
}

/// A store in [dir] with [installed] models already present and verified.
Future<ModelStore> fakeStore(
  Directory dir, {
  Set<WhisperModelSpec> installed = const {},
  Uri? base,
}) async {
  final store = ModelStore(
    baseDir: () async => dir,
    source: (m) => fakeSource(m, base: base),
  );
  for (final m in installed) {
    final src = File('${dir.path}/${m.fileName}.src')
      ..writeAsBytesSync(fakeModelBytes[m]!);
    await store.importFile(m, src);
    src.deleteSync();
  }
  return store;
}

/// Writes a WAV with a 220 Hz tone (speech-level energy) framed by quiet.
File speechLikeWav(
  String path, {
  int rate = 16000,
  int channels = 1,
  double seconds = 2,
  double amplitude = 0.3,
  double leadingSilence = 1,
}) {
  final n = (rate * seconds).round();
  final lead = (rate * leadingSilence).round();
  final total = lead * 2 + n;
  final data = ByteData(total * channels * 2);
  for (var i = 0; i < total; i++) {
    final voiced = i >= lead && i < lead + n;
    final v = voiced ? amplitude * math.sin(2 * math.pi * 220 * i / rate) : 0.0;
    for (var c = 0; c < channels; c++) {
      data.setInt16((i * channels + c) * 2, (v * 32767).round(), Endian.little);
    }
  }
  return File(path)..writeAsBytesSync(
    wavBytes(data.buffer.asUint8List(), rate: rate, channels: channels),
  );
}

Uint8List wavBytes(
  Uint8List pcm, {
  required int rate,
  int channels = 1,
  int bits = 16,
  int format = 1,
  int? declaredDataSize,
}) {
  final b = BytesBuilder();
  final h = ByteData(44);
  void id(int o, String s) {
    for (var i = 0; i < 4; i++) {
      h.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  id(0, 'RIFF');
  h.setUint32(4, 36 + pcm.length, Endian.little);
  id(8, 'WAVE');
  id(12, 'fmt ');
  h.setUint32(16, 16, Endian.little);
  h.setUint16(20, format, Endian.little);
  h.setUint16(22, channels, Endian.little);
  h.setUint32(24, rate, Endian.little);
  h.setUint32(28, rate * channels * bits ~/ 8, Endian.little);
  h.setUint16(32, channels * bits ~/ 8, Endian.little);
  h.setUint16(34, bits, Endian.little);
  id(36, 'data');
  h.setUint32(40, declaredDataSize ?? pcm.length, Endian.little);
  b
    ..add(h.buffer.asUint8List())
    ..add(pcm);
  return b.toBytes();
}

Float32List decodeFile(String path) =>
    PcmAudio.decodeWav(File(path).readAsBytesSync()).samples;
