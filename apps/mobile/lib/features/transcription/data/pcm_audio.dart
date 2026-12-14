import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart PCM utilities used before on-device transcription.
///
/// whisper.cpp needs 16 kHz, mono, 16-bit little-endian PCM. The recorder is
/// configured to produce exactly that, but files can still arrive in another
/// shape (a WAV whose header was never finalized after a crash, a stereo or
/// 44.1 kHz WAV, float samples). [PcmAudio.normalizeWav] turns any PCM WAV
/// into the canonical format, trims leading/trailing silence (less audio to
/// decode = lower latency and battery use) and reports whether the recording
/// contains speech-level energy at all.
///
/// Compressed formats (AAC/m4a) are not decoded here; see
/// `OfflineTranscriptionService`, which hands them to whisper_ggml's own
/// converter.
abstract final class PcmAudio {
  static const targetRate = 16000;

  /// RMS below this (on a 0..1 scale) over the whole clip is treated as
  /// silence. ≈ -46 dBFS: quieter than a whisper at arm's length with the
  /// recorder's auto-gain enabled, louder than a quiet room's noise floor.
  static const silenceRms = 0.005;

  /// Frame RMS above which a 30 ms frame is counted as "voiced".
  static const voicedFrameRms = 0.012;

  /// Shortest amount of voiced audio worth sending to the model.
  static const minVoicedMs = 250;

  /// Decodes a RIFF/WAVE byte buffer to mono float samples in -1..1.
  ///
  /// Supports PCM 8/16/24/32-bit integer and IEEE float 32/64, including
  /// WAVE_FORMAT_EXTENSIBLE headers. A data chunk whose declared size is 0 or
  /// runs past the end of the buffer (the recorder was killed before writing
  /// the final header) is read up to the end of the buffer.
  static DecodedPcm decodeWav(Uint8List bytes) {
    if (bytes.length < 12 ||
        _id(bytes, 0) != 'RIFF' ||
        _id(bytes, 8) != 'WAVE') {
      throw const AudioFormatException('not a RIFF/WAVE file');
    }
    final bd = ByteData.sublistView(bytes);
    int? format, channels, rate, bits;
    var offset = 12;
    for (var i = 0; i < 64 && offset + 8 <= bytes.length; i++) {
      final id = _id(bytes, offset);
      var size = bd.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      if (id == 'fmt ') {
        if (size < 16 || body + 16 > bytes.length) {
          throw const AudioFormatException('truncated fmt chunk');
        }
        format = bd.getUint16(body, Endian.little);
        channels = bd.getUint16(body + 2, Endian.little);
        rate = bd.getUint32(body + 4, Endian.little);
        bits = bd.getUint16(body + 14, Endian.little);
        if (format == 0xFFFE && size >= 40 && body + 26 <= bytes.length) {
          format = bd.getUint16(body + 24, Endian.little);
        }
      } else if (id == 'data') {
        if (format == null) {
          throw const AudioFormatException('data chunk before fmt chunk');
        }
        if (size == 0 || size == 0xFFFFFFFF || body + size > bytes.length) {
          size = bytes.length - body; // unfinished header: read what exists
        }
        return _decodeSamples(
          ByteData.sublistView(bytes, body, body + size),
          format: format,
          channels: channels!,
          rate: rate!,
          bits: bits!,
        );
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }
    throw const AudioFormatException('no data chunk');
  }

  static DecodedPcm _decodeSamples(
    ByteData data, {
    required int format,
    required int channels,
    required int rate,
    required int bits,
  }) {
    if (channels < 1 || channels > 8) {
      throw AudioFormatException('unsupported channel count $channels');
    }
    if (rate < 4000 || rate > 192000) {
      throw AudioFormatException('unsupported sample rate $rate');
    }
    final isFloat = format == 3;
    if (format != 1 && !isFloat) {
      throw AudioFormatException('unsupported WAV format $format');
    }
    final bytesPerSample = bits ~/ 8;
    if (bits % 8 != 0 ||
        (isFloat && bits != 32 && bits != 64) ||
        (!isFloat && (bytesPerSample < 1 || bytesPerSample > 4))) {
      throw AudioFormatException('unsupported bit depth $bits');
    }
    final frameBytes = bytesPerSample * channels;
    final frames = data.lengthInBytes ~/ frameBytes;
    final out = Float32List(frames);
    for (var f = 0; f < frames; f++) {
      var sum = 0.0;
      for (var c = 0; c < channels; c++) {
        final o = f * frameBytes + c * bytesPerSample;
        sum += _sample(data, o, bytesPerSample, isFloat);
      }
      out[f] = sum / channels;
    }
    return DecodedPcm(out, rate);
  }

  static double _sample(ByteData d, int o, int bytes, bool isFloat) {
    if (isFloat) {
      return bytes == 4
          ? d.getFloat32(o, Endian.little)
          : d.getFloat64(o, Endian.little);
    }
    switch (bytes) {
      case 1:
        return (d.getUint8(o) - 128) / 128.0; // 8-bit WAV is unsigned
      case 2:
        return d.getInt16(o, Endian.little) / 32768.0;
      case 3:
        var v =
            d.getUint8(o) | d.getUint8(o + 1) << 8 | d.getUint8(o + 2) << 16;
        if (v & 0x800000 != 0) v -= 0x1000000;
        return v / 8388608.0;
      default:
        return d.getInt32(o, Endian.little) / 2147483648.0;
    }
  }

  /// Band-limited linear resampler. Before downsampling, a moving-average
  /// low-pass sized to the ratio removes most content above the new
  /// Nyquist frequency (speech energy sits well below 8 kHz).
  static Float32List resample(Float32List input, int fromRate, int toRate) {
    if (fromRate == toRate || input.isEmpty) return input;
    var src = input;
    if (fromRate > toRate) {
      final win = (fromRate / toRate).ceil();
      if (win > 1) {
        final filtered = Float32List(src.length);
        var acc = 0.0;
        for (var i = 0; i < src.length; i++) {
          acc += src[i];
          if (i >= win) acc -= src[i - win];
          filtered[i] = acc / math.min(i + 1, win);
        }
        src = filtered;
      }
    }
    final outLen = (src.length * toRate / fromRate).floor();
    final out = Float32List(outLen);
    final step = fromRate / toRate;
    for (var i = 0; i < outLen; i++) {
      final pos = i * step;
      final j = pos.floor();
      final frac = pos - j;
      final a = src[j];
      final b = j + 1 < src.length ? src[j + 1] : a;
      out[i] = a + (b - a) * frac;
    }
    return out;
  }

  /// Energy analysis over 30 ms frames.
  static AudioStats analyze(Float32List samples, int rate) {
    if (samples.isEmpty) {
      return const AudioStats(
        durationMs: 0,
        rms: 0,
        peak: 0,
        voicedMs: 0,
        firstVoiced: 0,
        lastVoiced: 0,
      );
    }
    final frame = math.max(1, rate * 30 ~/ 1000);
    var sumSq = 0.0;
    var peak = 0.0;
    var voicedFrames = 0;
    int? first;
    var last = 0;
    for (var start = 0; start < samples.length; start += frame) {
      final end = math.min(samples.length, start + frame);
      var fs = 0.0;
      for (var i = start; i < end; i++) {
        final v = samples[i];
        fs += v * v;
        final a = v.abs();
        if (a > peak) peak = a;
      }
      sumSq += fs;
      if (math.sqrt(fs / (end - start)) >= voicedFrameRms) {
        voicedFrames++;
        first ??= start;
        last = end;
      }
    }
    return AudioStats(
      durationMs: samples.length * 1000 ~/ rate,
      rms: math.sqrt(sumSq / samples.length),
      peak: peak,
      voicedMs: voicedFrames * 30,
      firstVoiced: first ?? 0,
      lastVoiced: last,
    );
  }

  /// Encodes mono float samples as a 16-bit PCM WAV.
  static Uint8List encodeWav16(Float32List samples, int rate) {
    final dataLen = samples.length * 2;
    final b = ByteData(44 + dataLen);
    void id(int o, String s) {
      for (var i = 0; i < 4; i++) {
        b.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    id(0, 'RIFF');
    b.setUint32(4, 36 + dataLen, Endian.little);
    id(8, 'WAVE');
    id(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little); // PCM
    b.setUint16(22, 1, Endian.little); // mono
    b.setUint32(24, rate, Endian.little);
    b.setUint32(28, rate * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    id(36, 'data');
    b.setUint32(40, dataLen, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      b.setInt16(44 + i * 2, v, Endian.little);
    }
    return b.buffer.asUint8List();
  }

  /// Reads [input] (any PCM WAV), converts it to 16 kHz mono 16-bit, trims
  /// silence at both ends (keeping [padMs] of context) and writes it to
  /// [output]. Runs synchronously: call it inside an isolate.
  static NormalizeResult normalizeWav(
    String input,
    String output, {
    int padMs = 300,
  }) {
    final decoded = decodeWav(File(input).readAsBytesSync());
    final mono16k = resample(decoded.samples, decoded.rate, targetRate);
    final stats = analyze(mono16k, targetRate);
    if (stats.isSilent) {
      return NormalizeResult(stats: stats, outputPath: null);
    }
    final pad = targetRate * padMs ~/ 1000;
    final start = math.max(0, stats.firstVoiced - pad);
    final end = math.min(mono16k.length, stats.lastVoiced + pad);
    final trimmed = Float32List.sublistView(mono16k, start, end);
    File(output)
        .writeAsBytesSync(encodeWav16(trimmed, targetRate), flush: true);
    return NormalizeResult(stats: stats, outputPath: output);
  }

  static bool looksLikeWav(Uint8List head) =>
      head.length >= 12 && _id(head, 0) == 'RIFF' && _id(head, 8) == 'WAVE';

  static String _id(Uint8List b, int o) => String.fromCharCodes(b, o, o + 4);
}

class DecodedPcm {
  const DecodedPcm(this.samples, this.rate);
  final Float32List samples;
  final int rate;
}

class AudioStats {
  const AudioStats({
    required this.durationMs,
    required this.rms,
    required this.peak,
    required this.voicedMs,
    required this.firstVoiced,
    required this.lastVoiced,
  });

  final int durationMs;
  final double rms;
  final double peak;
  final int voicedMs;

  /// Sample offsets of the first and last voiced frame (16 kHz domain when
  /// produced by [PcmAudio.normalizeWav]).
  final int firstVoiced;
  final int lastVoiced;

  bool get isEmpty => durationMs == 0;

  /// No frame reached speech level, or too little of it to be a word.
  bool get isSilent =>
      isEmpty ||
      rms < PcmAudio.silenceRms && voicedMs < PcmAudio.minVoicedMs ||
      voicedMs < PcmAudio.minVoicedMs;
}

class NormalizeResult {
  const NormalizeResult({required this.stats, required this.outputPath});
  final AudioStats stats;

  /// null when the audio was empty or silent (nothing written).
  final String? outputPath;
}

class AudioFormatException implements Exception {
  const AudioFormatException(this.message);
  final String message;
  @override
  String toString() => 'AudioFormatException: $message';
}
