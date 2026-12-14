/// Which speech-to-text path a voice capture takes.
enum TranscriptionEngine {
  /// whisper.cpp on this device. Audio never leaves the phone.
  offline,

  /// The Supabase `transcribe-audio` Edge Function (needs a backend,
  /// an account and a connection).
  cloud,
}

/// Language hint passed to Whisper. Whisper has no separate Moroccan Darija
/// model: [darija] decodes with the Arabic token set and a Darija primer
/// prompt, and [mixed] lets the model detect the language per 30 s window
/// with a code-switching primer. Both are experimental.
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

  /// A short primer that conditions the decoder's vocabulary and script.
  /// It is a style hint only; it never contains instructions and is not
  /// added to the transcript.
  String? get initialPrompt => switch (this) {
    darija => 'كنتكلم بالدارجة المغربية. خاصني نشري الحليب ونتصل بماما غدا.',
    mixed =>
      'Ok donc demain je dois appeler Karim, ou bach nchri l7lib, '
          'and remind me about the meeting.',
    _ => null,
  };
}

/// One downloadable multilingual Whisper model.
///
/// Files are the official ggml conversions published by the whisper.cpp
/// project on Hugging Face (MIT-licensed weights from OpenAI Whisper).
/// [sha256] and [sizeBytes] were verified against the downloaded files;
/// a download that does not match both is discarded.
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
  );

  const WhisperModelSpec({
    required this.id,
    required this.fileName,
    required this.sizeBytes,
    required this.sha256,
    required this.approxRamMb,
  });

  final String id;
  final String fileName;
  final int sizeBytes;
  final String sha256;

  /// Peak memory while transcribing, from whisper.cpp's published figures.
  final int approxRamMb;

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
  });

  final String text;

  /// The language that was requested or detected (`null` when unknown).
  final String? language;
  final WhisperModelSpec model;
  final int audioMs;
  final Duration elapsed;
}
