/// Which speech-to-text path a voice capture takes.
enum TranscriptionEngine {
  /// whisper.cpp on this device. Audio never leaves the phone.
  offline,

  /// The Supabase `transcribe-audio` Edge Function (needs a backend,
  /// an account and a connection).
  cloud,
}

/// Language passed to whisper.cpp.
///
/// whisper.cpp only transcribes in the spoken language when it is told so:
/// with `auto` it first runs language identification on the first 30 s and
/// small models regularly mistake Arabic or Darija for English, after which
/// the decoder writes English (it looks like a translation). Choosing
/// [ar] or [darija] therefore forces the Arabic token (`ar`), and
/// translation is always disabled (see `WhisperGgmlEngine`).
///
/// Whisper has no separate Moroccan Darija model: [darija] decodes with the
/// Arabic language token. [mixed] (code-switching) keeps auto-detection.
/// No initial prompt is sent: the app keeps `max_context = 0` against
/// repetition loops, and with that setting whisper.cpp drops any initial
/// prompt anyway (verified in whisper.cpp 1.9.5 `whisper_full_with_state`).
enum SpeechLanguage {
  auto('auto'),
  en('en'),
  fr('fr'),
  ar('ar'),
  es('es'),
  darija('ar'),
  mixed('auto');

  const SpeechLanguage(this.whisperCode);

  /// Language code given to whisper.cpp (`auto` = detect).
  final String whisperCode;

  bool get isExperimental => this == darija || this == mixed;

  /// True when whisper.cpp picks the language itself.
  bool get detects => whisperCode == 'auto';

  /// Languages written in Arabic script.
  bool get isArabic => this == ar || this == darija;

  /// Code stored with the transcript (`ary` = Moroccan Arabic), or null
  /// when the language was auto-detected and is therefore unknown.
  String? get storedCode =>
      detects ? null : (this == darija ? 'ary' : whisperCode);
}

/// One downloadable multilingual Whisper model.
///
/// Files are the official ggml conversions published by the whisper.cpp
/// project on Hugging Face (MIT-licensed weights from OpenAI Whisper).
/// [sha256] and [sizeBytes] were verified against the downloaded files;
/// a download that does not match both is discarded. [small] is optional:
/// it is never downloaded without the user's explicit consent, and it is
/// only offered on devices with enough memory ([minDeviceRamMb]).
enum WhisperModelSpec {
  tiny(
    id: 'tiny',
    fileName: 'ggml-tiny.bin',
    sizeBytes: 77691713,
    sha256: 'be07e048e1e599ad46341c8d2a135645097a538221678b7acdd1b1919c6e1b21',
    approxRamMb: 273,
  ),
  base(
    id: 'base',
    fileName: 'ggml-base.bin',
    sizeBytes: 147951465,
    sha256: '60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe',
    approxRamMb: 388,
  ),
  small(
    id: 'small',
    fileName: 'ggml-small.bin',
    sizeBytes: 487601967,
    sha256: '1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b',
    approxRamMb: 852,
    minDeviceRamMb: 3500,
  );

  const WhisperModelSpec({
    required this.id,
    required this.fileName,
    required this.sizeBytes,
    required this.sha256,
    required this.approxRamMb,
    this.minDeviceRamMb = 0,
  });

  final String id;
  final String fileName;
  final int sizeBytes;
  final String sha256;

  /// Peak memory while transcribing, from whisper.cpp's published figures.
  final int approxRamMb;

  /// Physical memory below which the model is not offered: loading it
  /// next to the app on a smaller phone risks the OS killing the app.
  /// 0 = no requirement.
  final int minDeviceRamMb;

  /// Larger models are optional downloads that need an explicit choice.
  bool get isLarge => sizeBytes > 300 * 1024 * 1024;

  /// Whether a device with [deviceRamMb] of physical memory (null when the
  /// platform does not report it) may run this model. Unknown memory is
  /// treated conservatively for large models.
  bool supportedOn(int? deviceRamMb) =>
      minDeviceRamMb == 0 ||
      (deviceRamMb != null && deviceRamMb >= minDeviceRamMb);

  Uri get downloadUri => Uri.parse(
    'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$fileName',
  );

  int get sizeMb => (sizeBytes / (1024 * 1024)).round();

  static WhisperModelSpec? byId(String? id) {
    for (final m in values) {
      if (m.id == id) return m;
    }
    return null;
  }
}

enum SttFailureKind {
  /// The selected model is not on the device.
  modelMissing,

  /// The recording file is missing or contains no samples.
  emptyAudio,

  /// The recording contains no speech-level audio.
  silence,

  /// The device cannot run the native engine (platform or library).
  unsupportedDevice,

  /// whisper.cpp returned an error or no text.
  failed,
}

class SttFailure implements Exception {
  const SttFailure(this.kind, [this.message = '']);
  final SttFailureKind kind;
  final String message;
  @override
  String toString() =>
      'SttFailure($kind${message.isEmpty ? '' : ': $message'})';
}

class OfflineTranscript {
  const OfflineTranscript({
    required this.text,
    required this.language,
    required this.model,
    required this.audioMs,
    required this.elapsed,
    this.requested = SpeechLanguage.auto,
  });

  final String text;

  /// The language that was requested or detected (`null` when unknown).
  final String? language;

  /// The language setting used for this run (to offer a forced-language
  /// retry when automatic detection picked the wrong language).
  final SpeechLanguage requested;
  final WhisperModelSpec model;
  final int audioMs;
  final Duration elapsed;
}
