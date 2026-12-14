// Arabic transcription evaluation against the REAL whisper.cpp library.
//
// Measures, per model and language setting (forced `ar` vs `auto`):
// word error rate (WER), character error rate (CER), the share of outputs
// that are not in Arabic script (what users experience as "translated to
// English"), latency, real-time factor and peak memory of this process.
//
// Needs reference audio with transcripts; nothing is synthesized here:
//   VOICEMIND_WHISPER_MODELS  folder with ggml-tiny.bin / ggml-base.bin /
//                             ggml-small.bin
//   VOICEMIND_AR_EVAL_DIR     folder with manifest.tsv
//                             (`<file.wav>\t<reference transcript>`) and the
//                             WAV files
//   VOICEMIND_AR_EVAL_LIMIT   optional, max utterances (default all)
//   LD_LIBRARY_PATH / WHISPER_GGML_LIB  as for offline_whisper_native_test
// Writes build/arabic_stt_report.json. Skipped when not configured.
@Tags(['native'])
library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:voicemind/features/ai_processing/domain/text_normalizer.dart';
import 'package:voicemind/features/transcription/data/model_store.dart';
import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

final _models = Platform.environment['VOICEMIND_WHISPER_MODELS'];
final _dir = Platform.environment['VOICEMIND_AR_EVAL_DIR'];
final _limit = int.tryParse(
  Platform.environment['VOICEMIND_AR_EVAL_LIMIT'] ?? '',
);

/// Scoring form: diacritics, punctuation and spelling variants removed so
/// only real recognition errors count.
String scoringForm(String s) =>
    TextNormalizer.fold(TextNormalizer.prepare(s))
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

int _edits<T>(List<T> a, List<T> b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      cur[j] = math.min(
        math.min(cur[j - 1] + 1, prev[j] + 1),
        prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
      );
    }
    prev = cur;
  }
  return prev[b.length];
}

/// (word edits, reference words, char edits, reference chars)
(int, int, int, int) errorCounts(String reference, String hypothesis) {
  final r = scoringForm(reference), h = scoringForm(hypothesis);
  final rw = r.split(' ').where((w) => w.isNotEmpty).toList();
  final hw = h.split(' ').where((w) => w.isNotEmpty).toList();
  final rc = r.replaceAll(' ', '').split('');
  final hc = h.replaceAll(' ', '').split('');
  return (_edits(rw, hw), rw.length, _edits(rc, hc), rc.length);
}

/// True when most letters are not Arabic (e.g. an English rendering).
bool notArabicScript(String s) {
  final letters = RegExp(r'\p{L}', unicode: true).allMatches(s).length;
  if (letters == 0) return false;
  final arabic = RegExp('[ء-ي]').allMatches(s).length;
  return arabic / letters < 0.5;
}

int? _peakRssMb() {
  try {
    final m = RegExp(r'VmHWM:\s+(\d+) kB')
        .firstMatch(File('/proc/self/status').readAsStringSync());
    return m == null ? null : int.parse(m.group(1)!) ~/ 1024;
  } catch (_) {
    return null;
  }
}

void main() {
  test('WER/CER helpers', () {
    expect(errorCounts('غدا عندي اجتماع', 'غداً عندي اجتماع'), (0, 3, 0, 13));
    expect(errorCounts('غدا عندي اجتماع', 'غدا اجتماع').$1, 1);
    expect(notArabicScript('Tomorrow I have a meeting'), isTrue);
    expect(notArabicScript('غدا عندي meeting'), isFalse);
  });

  final skip = _models == null || _dir == null
      ? 'VOICEMIND_WHISPER_MODELS / VOICEMIND_AR_EVAL_DIR not set'
      : null;

  test(
    'Arabic STT report: forced ar vs auto, per model',
    () async {
      final lib = Platform.environment['WHISPER_GGML_LIB'];
      if (Platform.isMacOS && lib != null) DynamicLibrary.open(lib);
      final rows = File('$_dir/manifest.tsv')
          .readAsLinesSync()
          .where((l) => l.contains('\t'))
          .map((l) => l.split('\t'))
          .take(_limit ?? 1 << 30)
          .toList();
      final root = await Directory.systemTemp.createTemp('vm_ar_eval_');
      final store = ModelStore(baseDir: () async => root);
      final stt = OfflineTranscriptionService(
        store: store,
        engine: WhisperGgmlEngine(),
        tempDir: () async => root,
        // The memory gate is a product decision; the eval measures.
        deviceRamMb: () async => 1 << 20,
      );
      final results = <String, Object>{};
      final samples = <Map<String, Object?>>[];
      for (final m in WhisperModelSpec.values) {
        final f = File('$_models/${m.fileName}');
        if (!f.existsSync()) continue;
        await store.importFile(m, f);
        for (final lang in [SpeechLanguage.ar, SpeechLanguage.auto]) {
          var we = 0, wn = 0, ce = 0, cn = 0, latin = 0, audioMs = 0, ms = 0;
          for (final r in rows) {
            final t = await stt.transcribe(
              audioPath: '$_dir/${r[0]}',
              model: m,
              language: lang,
            );
            final (a, b, c, d) = errorCounts(r[1], t.text);
            we += a;
            wn += b;
            ce += c;
            cn += d;
            if (notArabicScript(t.text)) latin++;
            audioMs += t.audioMs;
            ms += t.elapsed.inMilliseconds;
            if (samples.length < 12 || notArabicScript(t.text)) {
              samples.add({
                'model': m.id,
                'language': lang.name,
                'file': r[0],
                'reference': r[1],
                'hypothesis': t.text,
              });
            }
          }
          results['${m.id}/${lang.name}'] = {
            'utterances': rows.length,
            'wer': double.parse((we / wn).toStringAsFixed(3)),
            'cer': double.parse((ce / cn).toStringAsFixed(3)),
            'non_arabic_output': '$latin/${rows.length}',
            'audio_s': (audioMs / 1000).toStringAsFixed(1),
            'transcribe_s': (ms / 1000).toStringAsFixed(1),
            'real_time_factor': double.parse((ms / audioMs).toStringAsFixed(3)),
            'process_peak_rss_mb_so_far': _peakRssMb(),
          };
          // ignore: avoid_print
          print(
            'AR_STT ${m.id}/${lang.name} ${jsonEncode(results['${m.id}/${lang.name}'])}',
          );
        }
        await stt.releaseModel();
      }
      Directory('build').createSync(recursive: true);
      File('build/arabic_stt_report.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'engine':
              'whisper.cpp 1.9.5 via whisper_ggml 2.14.1, CPU, '
              'greedy + temperature fallback, translate=false, no prompt',
          'host':
              '${Platform.operatingSystem} ${Platform.numberOfProcessors} '
              'cores (NOT a phone)',
          'threads': OfflineTranscriptionService.threadCount(),
          'scoring':
              'diacritics, punctuation and alef/taa/yaa variants '
              'normalized before WER/CER',
          'results': results,
          'samples': samples,
        }),
      );
      await root.delete(recursive: true);
    },
    skip: skip,
    timeout: const Timeout(Duration(hours: 2)),
  );
}
