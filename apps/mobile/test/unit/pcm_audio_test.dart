import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voicemind/features/transcription/data/pcm_audio.dart';

import '../helpers/stt_fakes.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('pcm'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('decodeWav', () {
    test('16-bit mono keeps values and rate', () {
      final pcm = ByteData(8)
        ..setInt16(0, 16384, Endian.little)
        ..setInt16(2, -16384, Endian.little)
        ..setInt16(4, 32767, Endian.little)
        ..setInt16(6, 0, Endian.little);
      final d = PcmAudio.decodeWav(
        wavBytes(pcm.buffer.asUint8List(), rate: 16000),
      );
      expect(d.rate, 16000);
      expect(d.samples, hasLength(4));
      expect(d.samples[0], closeTo(0.5, 1e-4));
      expect(d.samples[1], closeTo(-0.5, 1e-4));
    });

    test('stereo is down-mixed to mono', () {
      final pcm = ByteData(4)
        ..setInt16(0, 32767, Endian.little)
        ..setInt16(2, -32767, Endian.little);
      final d = PcmAudio.decodeWav(
        wavBytes(pcm.buffer.asUint8List(), rate: 44100, channels: 2),
      );
      expect(d.samples.single, closeTo(0, 1e-4));
    });

    test('24-bit, 8-bit and float32 samples', () {
      final p24 = Uint8List.fromList([0x00, 0x00, 0x40]); // +0.5
      expect(
        PcmAudio.decodeWav(wavBytes(p24, rate: 16000, bits: 24)).samples.single,
        closeTo(0.5, 1e-4),
      );
      final p8 = Uint8List.fromList([192]); // +0.5 (unsigned)
      expect(
        PcmAudio.decodeWav(wavBytes(p8, rate: 16000, bits: 8)).samples.single,
        closeTo(0.5, 1e-2),
      );
      final pf = ByteData(4)..setFloat32(0, -0.25, Endian.little);
      expect(
        PcmAudio.decodeWav(
          wavBytes(pf.buffer.asUint8List(), rate: 16000, bits: 32, format: 3),
        ).samples.single,
        closeTo(-0.25, 1e-6),
      );
    });

    test('unfinished header (data size 0) reads to end of file', () {
      final pcm = Uint8List(3200); // 100 ms
      final d = PcmAudio.decodeWav(
        wavBytes(pcm, rate: 16000, declaredDataSize: 0),
      );
      expect(d.samples, hasLength(1600));
    });

    test('rejects non-WAV and unsupported encodings', () {
      expect(
        () => PcmAudio.decodeWav(Uint8List.fromList(List.filled(64, 1))),
        throwsA(isA<AudioFormatException>()),
      );
      expect(
        () =>
            PcmAudio.decodeWav(wavBytes(Uint8List(8), rate: 16000, format: 6)),
        throwsA(isA<AudioFormatException>()),
      );
    });
  });

  group('resample', () {
    test('44.1 kHz → 16 kHz keeps duration and a 440 Hz tone', () {
      const from = 44100;
      final x = Float32List.fromList([
        for (var i = 0; i < from; i++) math.sin(2 * math.pi * 440 * i / from),
      ]);
      final y = PcmAudio.resample(x, from, 16000);
      expect(y.length, 16000);
      // Count zero crossings ≈ 2 × 440 per second.
      var zc = 0;
      for (var i = 1; i < y.length; i++) {
        if ((y[i - 1] < 0) != (y[i] < 0)) zc++;
      }
      expect(zc, inInclusiveRange(860, 900));
    });

    test('8 kHz → 16 kHz upsamples', () {
      final y = PcmAudio.resample(Float32List(8000), 8000, 16000);
      expect(y.length, 16000);
    });
  });

  group('analyze / normalizeWav', () {
    test('digital silence is reported as silent and nothing is written', () {
      final f = File('${tmp.path}/s.wav')
        ..writeAsBytesSync(wavBytes(Uint8List(32000 * 2), rate: 16000));
      final r = PcmAudio.normalizeWav(f.path, '${tmp.path}/o.wav');
      expect(r.stats.isSilent, isTrue);
      expect(r.outputPath, isNull);
      expect(File('${tmp.path}/o.wav').existsSync(), isFalse);
    });

    test('low room noise is silent; a tone is not', () {
      final rnd = math.Random(1);
      final noise = Float32List.fromList([
        for (var i = 0; i < 16000; i++) (rnd.nextDouble() - 0.5) * 0.004,
      ]);
      expect(PcmAudio.analyze(noise, 16000).isSilent, isTrue);
      final tone = Float32List.fromList([
        for (var i = 0; i < 16000; i++) 0.2 * math.sin(i / 10),
      ]);
      expect(PcmAudio.analyze(tone, 16000).isSilent, isFalse);
    });

    test('44.1 kHz stereo speech-like audio → 16 kHz mono, trimmed', () {
      final src = speechLikeWav(
        '${tmp.path}/in.wav',
        rate: 44100,
        channels: 2,
        seconds: 2,
        leadingSilence: 2,
      );
      final r = PcmAudio.normalizeWav(src.path, '${tmp.path}/out.wav');
      expect(r.outputPath, isNotNull);
      final out = PcmAudio.decodeWav(File(r.outputPath!).readAsBytesSync());
      expect(out.rate, 16000);
      // 2 s of tone + 2 × 300 ms padding (± one 30 ms frame).
      expect(out.samples.length / 16000, closeTo(2.6, 0.08));
      expect(r.stats.durationMs, closeTo(6000, 5));
    });

    test('encodeWav16 output is the canonical whisper.cpp format', () {
      final bytes = PcmAudio.encodeWav16(Float32List(160), 16000);
      final b = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(b.getUint16(20, Endian.little), 1); // PCM
      expect(b.getUint16(22, Endian.little), 1); // mono
      expect(b.getUint32(24, Endian.little), 16000);
      expect(b.getUint16(34, Endian.little), 16);
      expect(b.getUint32(40, Endian.little), 320);
    });
  });
}
