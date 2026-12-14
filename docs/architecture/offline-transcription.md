# Offline speech-to-text (on-device Whisper)

VoiceMind can transcribe recordings **on the phone** with [whisper.cpp](https://github.com/ggml-org/whisper.cpp).
It needs no account, no backend, no paid API and no connection once a model is installed. The cloud path
(Supabase `transcribe-audio`) is unchanged and stays available in builds that configure a backend.

Status: implemented and tested on Linux against the **real** whisper.cpp library and the **real** models
(see "Verification"). It has **not** been built for or run on iOS or Android in this repository's
environment. See "Not verified".

## Flow

```mermaid
sequenceDiagram
  participant U as User
  participant R as RecordingScreen
  participant P as CaptureProcessor
  participant S as OfflineTranscriptionService
  participant W as whisper.cpp (background isolate)
  participant X as LocalRuleParser
  U->>R: record
  R->>R: 16 kHz mono PCM16 WAV (record package, on-device engine)
  U->>R: stop → capture saved (status recorded)
  R->>P: process(capture)
  P->>S: transcribe(model, language)
  S->>S: model installed? (size + verified SHA-256 marker)
  S->>S: background isolate: decode WAV → mono → resample 16 kHz → silence gate → trim
  S->>W: whisper_full (threads ≤ 4, no timestamps, max_context 0)
  W-->>S: text (+ progress callbacks)
  S->>S: drop non-speech tags/hallucinations, repair "by"→"buy"
  S-->>P: transcript
  P->>P: save transcript (status transcribed); delete audio unless retention on
  P-->>U: editable transcript ("Check your transcript")
  U->>P: Organize (possibly edited text)
  P->>X: offline parser (or cloud AI if the user prefers it and is online)
  P-->>U: review screen: approve → saved locally (Drift)
```

Processing-screen stages (on-device path): **Loading speech model → Transcribing audio (with %) → Organizing
your thoughts → Ready for review**. The cloud path keeps its original stages.

## Components

| File | Role |
|---|---|
| `lib/features/transcription/domain/transcription_models.dart` | `TranscriptionEngine`, `SpeechLanguage` (auto/en/fr/ar/es/darija/mixed), `WhisperModelSpec` catalog (URL, size, SHA-256), failure kinds |
| `lib/features/transcription/data/pcm_audio.dart` | Pure-Dart WAV decoder (8/16/24/32-bit int, float, extensible, unfinished headers), down-mix, band-limited resampler, energy/silence analysis, PCM16 WAV encoder |
| `lib/features/transcription/data/model_store.dart` | Download (resumable via HTTP Range), progress, size + SHA-256 verification in a background isolate, atomic install, delete, re-verify, import, storage usage, iCloud-backup exclusion |
| `lib/features/transcription/data/offline_transcription_service.dart` | Validation → conversion → `WhisperEngine` → cleanup; failure mapping; one inference at a time; idle model release |
| `lib/features/transcription/data/transcription_providers.dart` | Riverpod providers, `SttPrefs` (user choice resolved against the build), `ModelInstallController` |
| `lib/features/transcription/presentation/transcription_settings_screen.dart` | Settings: engine, automatic language detection, language, model selection, download/resume/verify/re-download/delete, storage used |
| `lib/features/transcription/presentation/model_download.dart` | Consent dialog and progress widget |
| `lib/features/ai_processing/data/capture_processor.dart` | Routes a voice capture to on-device or cloud transcription; emits `TranscriptReadyUpdate` / `SttProblemUpdate` |
| `lib/features/ai_processing/presentation/processing_screen.dart` | Stage list, editable transcript, recovery actions |

### Engine integration: `whisper_ggml`
- Package: [`whisper_ggml`](https://pub.dev/packages/whisper_ggml) **2.14.1** (MIT, published 2026-12-07,
  bundles **whisper.cpp v1.9.5**, CPU backend; Accelerate on Apple). Chosen over `whisper_ggml_plus` (last
  release April 2026, older whisper.cpp 1.8.3) and `whisper_flutter_new` (last release 2024). It supports
  Android, iOS, macOS, Linux and Windows through FFI, and runs inference in `Isolate.run`, so the UI thread never
  blocks.
- Compatibility: resolved with Flutter 3.50.3 / Dart 3.14.3 (`flutter pub get`), analyzer clean. The plugin's
  Linux CMake build compiled here and its library ran the native tests.
- Platform requirements it adds: **iOS ≥ 15.6** (the Runner target was raised from 15.0) and Android **NDK
  29.0.13113456** (set in `android/app/build.gradle.kts`). Android minSdk stays 24.
- The app calls the plugin's low-level `Whisper.transcribe` with an explicit model path, so it controls where
  models live and gets real errors instead of `null`.

## Model management
- Models: `ggml-tiny.bin` (77,691,713 bytes), `ggml-base.bin` (147,951,465 bytes) and the optional
  `ggml-small.bin` (487,601,967 bytes, SHA-256 `1be3a9b2…a987b`). All are multilingual, from
  `huggingface.co/ggerganov/whisper.cpp` (the whisper.cpp project's official host). Every SHA-256 value in
  `WhisperModelSpec` was **checked against a freshly downloaded file** on 2026-12-14.
- **Small is gated.**
  - It is only offered when the device reports at least 3.5 GB of physical memory (`/proc/meminfo` on Android,
    `ProcessInfo.physicalMemory` through the `voicemind/files` channel on iOS). When the memory is unknown, it
    is not offered.
  - Its consent dialog adds a large-download warning (Wi-Fi, slower, about 852 MB of memory).
  - The service refuses to run it on a smaller device and reports "unsupported device", so the user can type
    the text or pick Tiny/Base.
  - It is never downloaded automatically, and Tiny stays the default.
- **Consent first**: the download dialog states the model, size, source and that it stays on the device.
  Nothing downloads automatically.
- **Progress**: streamed bytes, throttled to one update per 256 KB. Then "Verifying integrity…".
- **Integrity**: data goes to `<file>.part`. Only when the size and SHA-256 match is it renamed into place and a
  `<file>.sha256` marker written. The pre-transcription check is size + marker (fast). "Verify" re-hashes the
  whole file and deletes it if it was altered.
- **Interrupted downloads** keep the `.part` file. "Resume" sends `Range: bytes=N-`. A server that answers 200
  instead of 206 makes the store restart from zero rather than corrupt the file.
- **Insufficient storage**: `ENOSPC` while writing maps to a specific message. The partial file is kept.
- **Location**: `<Application Support>/models/whisper/`. iOS marks the folder and the model `isExcludedFromBackup`
  through the `voicemind/files` method channel in `AppDelegate.swift`. Android app backup is already disabled
  (`allowBackup=false`).
- **Delete / replace**: per model, from settings. Re-download deletes and downloads again with the same checks.
  `importFile` installs a file obtained another way, through the same verification.
- **Offline**: once installed, nothing in the on-device path touches the network. The acceptance test enforces
  this with an `HttpOverrides` that fails on any connection attempt.

## Languages
| Setting | whisper.cpp `language` | Notes |
|---|---|---|
| Automatic detection (default) | `auto` | whisper.cpp identifies the language from the first 30 s |
| English / Français / العربية / Español | `en` / `fr` / `ar` / `es` | fixed language: no detection step (faster, no misdetection) |
| Moroccan Darija (**experimental**) | `ar` | Whisper has no Darija model: decoded with the Arabic token, output in Arabic script |
| Mixed (**experimental**) | `auto` | detection runs once per recording, so mid-sentence switching is weak |

`is_translate` is always sent as `false`, and no initial prompt is sent (see below). The transcript stores
`ar`, `ary` (Darija) or the fixed language. After automatic detection it stores nothing, because the plugin does
not return the detected language.

### Arabic: why transcripts came out "translated" into English, and the fix
Inspected in the installed plugin (`whisper_ggml` 2.14.1; the Android `main.cpp` and the iOS
`whisper_flutter_plus.cpp` read the same JSON keys; whisper.cpp 1.9.5 sources are identical on every platform):
- The app never enabled translation. `is_translate` reaches `wparams.translate` unchanged, and it was already
  `false` by default. It is now set explicitly and asserted in tests for every language setting.
- The English output came from **automatic language identification**. With `auto`, whisper.cpp picks the
  most likely language token, and small models regularly pick the wrong one for Arabic. Decoding then runs with
  that token. Measured on real Arabic speech (below): with `auto`, tiny returned 2/30 utterances in another
  script (detected as Hebrew and Latin). With `ar` forced, it returned 0/30.
- **Fix**: «العربية» and «الدارجة» always send `ar`, and only "Automatic detection" sends `auto`.
  - The settings screen explains the risk while automatic detection is on.
  - The transcript review offers **"Wrong language? Transcribe again in…"**, which re-runs whisper.cpp on the
    same recording with a forced language. To make that possible, on-device captures keep their audio until
    the transcript is confirmed, then delete it.
- **Initial prompts removed.**
  - The Darija and mixed primers contained sample personal content ("ماما", "Karim", "milk").
  - More importantly, they were never used. With `n_max_text_ctx = 0` (`max_context: 0`, kept to stop
    repetition loops), whisper.cpp skips all prompt tokens (`whisper_full_with_state`:
    `if (params.n_max_text_ctx > 0 …)`).
  - Re-enabling prompts would mean re-enabling cross-window context, which is the main source of looping
    hallucinations on long recordings. So no prompt is sent.
- **Decoding parameters actually available.** The plugin exposes only threads, language, translate,
  timestamps, initial prompt, `no_context`, `max_context`, `suppress_non_speech_tokens`, diarize, VAD and
  split-on-word.
  - Beam size, temperature and the entropy/log-prob thresholds are not exposed. `no_fallback` is parsed but
    never applied.
  - Decoding therefore stays greedy, with whisper.cpp's default temperature fallback (0 → +0.2 when the
    compression-ratio or log-prob checks fail). That fallback is what rejects looping output.
  - The app sends `no_context: true`, `max_context: 0` and `suppress_non_speech_tokens: true`.
  - It also removes known subtitle hallucinations («ترجمة نانسي قنقر», "Sous-titrage …") and collapses
    phrases repeated 3+ times.
- **Larger model**: Whisper **Small** is offered as an optional download (below). It is the cheapest step up
  for Arabic.

### Arabic accuracy measured
Real Arabic speech: 30 utterances from **Google FLEURS `ar_eg` dev** (CC-BY-4.0: Egyptian speakers reading MSA,
339.7 s of audio; not committed). Run on 2026-12-14 with `test/native/arabic_stt_eval_test.dart` on a Linux
container (4 vCPU, 3 threads; **not a phone**). Before WER/CER, diacritics, punctuation and alef/taa/yaa
variants are normalized.

| Model | Language | WER | CER | Output not in Arabic script | Transcribe time (RTF) | Process peak RSS |
|---|---|---|---|---|---|---|
| tiny | `ar` (forced) | 0.624 | 0.240 | 0/30 | 22.9 s (0.067) | 340 MB |
| tiny | `auto` | 0.632 | 0.290 | **2/30** (detected Hebrew, Latin) | 37.3 s (0.110) | 353 MB |
| base | `ar` (forced) | 0.509 | 0.192 | 0/30 | 42.6 s (0.125) | 488 MB |
| base | `auto` | 0.524 | 0.226 | **1/30** | 70.0 s (0.206) | 493 MB |
| small | `ar` (forced) | **0.278** | **0.090** | 0/30 | 147.5 s (0.434) | 954 MB |
| small | `auto` | 0.278 | 0.090 | 0/30 | 255.5 s (0.752) | 956 MB |

- Forcing `ar` removed every wrong-script output.
- Forcing `ar` lowered CER, and it cut transcription time by 39–42% because the detection pass is skipped.
- Small more than halves the errors of Tiny.
- Peak RSS is the whole test process, cumulative within the run (models run in the order tiny → base → small).
- These figures are clean read MSA. Phone recordings, noise and **Darija** will be worse. **Darija speech was not
  evaluated**: no licensed recordings were available.

Transcripts are untrusted data for the parser and the cloud extractor.

## Performance, memory and battery
- **Audio format**: on-device mode records WAV PCM 16 kHz mono (≈1.9 MB/min) directly, so there is no lossy
  decode step and FFmpeg never runs. AAC captures (cloud mode, or older captures) still work: the plugin converts
  them with FFmpegKit.
- **Silence gate**: empty or silent recordings are rejected before the model loads, so no CPU is spent.
  Leading and trailing silence is trimmed (with 300 ms of padding) to cut decode time.
- **Threads**: `min(4, cores − 1)`. Four is whisper.cpp's sweet spot on phones; more threads use more battery
  without lowering latency.
- **Decoding**: greedy, no timestamps, `max_context 0` (stops repetition loops), non-speech tokens suppressed.
- **Memory**: one inference at a time. The model stays loaded for 90 s after a transcription (fast back-to-back
  captures) and is released after that idle period, when the app goes to the background (`AppLifecycleListener`),
  or when a model is deleted. Peak memory from whisper.cpp's published figures: tiny ≈ 273 MB, base ≈ 388 MB,
  small ≈ 852 MB.
- **Measured here** (Linux x86_64, 4 vCPU with AVX2, 3 threads, real models): tiny transcribes 4–5 s of speech
  in **0.5–1.1 s**, base in **1.3–2.3 s** (real-time factor ≈ 0.1–0.5; automatic detection costs more than a
  fixed language). **Phone latency has not been measured.** Expect it to be slower on mid-range Android devices.

## Error handling
| Situation | Detected by | User sees | Capture status |
|---|---|---|---|
| Model not installed | store check before loading | "isn't installed yet" + **Download model** (consent) + Type it instead | `needs_transcript` (audio kept; retried after download) |
| Empty / unreadable audio | file size, WAV parsing | Record again / Type it instead | `needs_transcript` |
| Silence | energy analysis; output with only `[BLANK_AUDIO]`-style tags | "We didn't hear any speech" + Record again / Type | `needs_transcript` |
| Interrupted download | network error mid-stream | "Download interrupted… tap Resume" | n/a |
| Insufficient storage | `ENOSPC` | "Not enough free storage" | n/a |
| Corrupted model | SHA-256 at install / Verify; whisper "failed to load model" | integrity message; file removed | `needs_transcript` |
| Transcription failure | engine error | Retry / Type it instead | `failed` (audio kept) |
| Unsupported device | platform check; native library fails to load; model needs more memory than the device has | message + Type it instead; option disabled in settings (Small: "Needs a device with at least 4 GB of memory") | `needs_transcript` |
| Wrong language detected | the user sees an English or other-script transcript | **Transcribe again in…** (forced language, same recording) | `transcribed` |

Manual typing stays available everywhere (the **Type** button on the recording screen, and "Type it instead" on
every problem screen).

## Privacy
- On-device transcription never uploads audio. The cloud-processing notice is shown only when the cloud engine
  is selected.
- Raw audio of an on-device capture is kept on the device until the user confirms the transcript (so it can be
  re-transcribed in another language), then deleted right after the items are organized, unless "Keep audio
  recordings" is on. Converted temporary WAVs are deleted after every run.
- Nothing about transcripts goes to analytics. Logs contain only the model id, durations and failure kinds
  (`LogRedactor`).
- Downloading a model contacts Hugging Face (IP address, user agent). The privacy-policy draft says so.

## Licenses (verified 2026-12-14)
| Component | License | Commercial redistribution | Notes |
|---|---|---|---|
| whisper.cpp / ggml (vendored in the plugin) | MIT (© The ggml authors) | ✅ | notice shown in Settings → Open-source licenses |
| `whisper_ggml` plugin | MIT (© Hrvoje Cukman) | ✅ | auto-registered by Flutter |
| OpenAI Whisper model weights (tiny, base) | MIT (© 2022 OpenAI): "code and model weights are released under the MIT License" | ✅ | notice registered in-app |
| ggml conversions on Hugging Face (`ggerganov/whisper.cpp`) | MIT (repo license tag) | ✅ | downloaded at runtime, never bundled or committed |
| nlohmann/json (vendored) | MIT | ✅ | notice registered in-app |
| dr_wav (vendored) | Public domain or MIT-0 | ✅ | |
| `ffmpeg_kit_flutter_new_min` 3.7.2 (transitive dependency of `whisper_ggml`) + FFmpeg 8.1.2 "min" build | **LGPL-3.0** (no GPL codecs in the *min* variant) | ⚠️ allowed **with LGPL obligations** | see below |
| `crypto`, `dio`, `path_provider` | BSD-3 / MIT / BSD-3 | ✅ | |

**FFmpegKit (LGPL) obligations.** `whisper_ggml` depends on FFmpegKit to convert non-WAV audio. VoiceMind records
WAV in on-device mode, so FFmpeg doesn't run in normal use, but the library is still **linked and shipped** in
the app. Before release: include the LGPL-3.0 and FFmpeg notices (Flutter registers the plugin's LICENSE
automatically; also add FFmpeg's), keep FFmpeg dynamically linked (the iOS xcframeworks and Android `.so` files
are separate libraries), state where the exact FFmpeg source can be obtained, and **have counsel confirm App
Store distribution**. If that isn't acceptable, the clean alternative is a fork or `dependency_overrides` of
`whisper_ggml` without FFmpegKit, or switching to `whisper_ggml_plus` (MIT, no FFmpeg). Both require
re-verification. The iOS build also downloads the prebuilt FFmpeg xcframeworks from GitHub releases
(`sk3llo/ffmpeg_kit_flutter`) on first build.

## Verification
Run in this repository's Linux container (see TESTING.md for commands):
- **Real engine, real models** (`test/native/offline_whisper_native_test.dart`, 8 tests + optional eval): EN, FR,
  ES and AR fixtures through `OfflineTranscriptionService` → whisper.cpp; silence rejection; and the
  **acceptance test**. In that test a recorded WAV goes through the real whisper.cpp, then the editable transcript,
  then the offline parser, and ends with a reminder ("Call Sarah", tomorrow 17:00) and a shopping list ready for
  review. Capture status is `review` and the raw audio is deleted. The network is blocked (`HttpOverrides`, zero
  attempts) and the cloud client throws if called.
- **Keyword recall** on 10 neural-TTS sentences (Piper voices, not committed: two voices have unclear licenses),
  explicit language:

  | Model | EN | FR | ES | AR (MSA) |
  |---|---|---|---|---|
  | tiny | 1.00 | 0.89 | 0.67 | 0.58 |
  | base | 1.00 | 0.89 | 1.00 | 0.83 |

  Automatic detection gave identical recall. Synthetic voices are cleaner than phone recordings. These numbers
  show the integration works; they are **not** an accuracy claim. **No Darija or code-switched speech was
  evaluated** (no recordings available).

## Not verified
- iOS Simulator / iPhone and Android emulator / devices: no Xcode and no Android SDK in this environment.
  The Swift method channel, the iOS 15.6 deployment target, the NDK 29 build and on-device latency, memory and
  thermals are **untested**.
- Real microphone recordings, accents, noise, Moroccan Darija, mixed-language speech (Arabic was measured only
  on read MSA from FLEURS).
- Whisper Small on a phone: latency, memory and thermals. The iOS `physicalMemoryMb` channel method.
- The new CI job `offline-stt-native` (written, not run on GitHub).
