import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/providers.dart';
import '../../../core/services/settings_controller.dart';
import '../domain/transcription_models.dart';
import 'device_memory.dart';
import 'model_store.dart';
import 'offline_transcription_service.dart';

/// Physical memory in MB (null when the platform does not report it).
final deviceRamProvider = FutureProvider<int?>(
  (ref) => DeviceMemory.physicalMb(),
);

final modelStoreProvider = Provider<ModelStore>(
  (ref) => ModelStore(baseDir: getApplicationSupportDirectory),
);

final whisperEngineProvider = Provider<WhisperEngine>(
  (ref) => WhisperGgmlEngine(),
);

final offlineTranscriptionProvider = Provider<OfflineTranscriptionService>((
  ref,
) {
  final s = OfflineTranscriptionService(
    store: ref.watch(modelStoreProvider),
    engine: ref.watch(whisperEngineProvider),
  );
  ref.onDispose(() => unawaited(s.releaseModel()));
  return s;
});

/// The user's speech-to-text preferences, resolved against what this build
/// can actually do (cloud needs a configured backend).
class SttPrefs {
  const SttPrefs({
    required this.engine,
    required this.model,
    required this.language,
    required this.cloudAvailable,
  });

  final TranscriptionEngine engine;
  final WhisperModelSpec model;
  final SpeechLanguage language;
  final bool cloudAvailable;

  bool get autoDetect => language == SpeechLanguage.auto;
}

final sttPrefsProvider = Provider<SttPrefs>((ref) {
  final s = ref.watch(settingsProvider);
  final hasBackend = ref.watch(appConfigProvider).hasBackend;
  final chosen = TranscriptionEngine.values.asNameMap()[s.sttEngine];
  return SttPrefs(
    // Default: cloud when this build has a backend (previous behaviour),
    // on-device otherwise. Cloud is never forced without a backend.
    engine: !hasBackend
        ? TranscriptionEngine.offline
        : chosen ?? TranscriptionEngine.cloud,
    model: WhisperModelSpec.byId(s.sttModel) ?? WhisperModelSpec.tiny,
    language:
        SpeechLanguage.values.asNameMap()[s.sttLanguage] ?? SpeechLanguage.auto,
    cloudAvailable: hasBackend,
  );
});

enum ModelStatus {
  checking,
  notInstalled,
  partial,
  downloading,
  verifying,
  installed,
  failed,
}

class ModelInstallState {
  const ModelInstallState(
    this.status, {
    this.progress = 0,
    this.partialBytes = 0,
    this.error,
  });

  final ModelStatus status;
  final double progress;
  final int partialBytes;
  final ModelErrorKind? error;

  bool get isBusy =>
      status == ModelStatus.downloading || status == ModelStatus.verifying;
}

final modelInstallProvider =
    NotifierProvider<
      ModelInstallController,
      Map<WhisperModelSpec, ModelInstallState>
    >(ModelInstallController.new);

/// Download / verify / delete state for every catalog model.
class ModelInstallController
    extends Notifier<Map<WhisperModelSpec, ModelInstallState>> {
  final _cancel = <WhisperModelSpec, CancelToken>{};

  ModelStore get _store => ref.read(modelStoreProvider);

  @override
  Map<WhisperModelSpec, ModelInstallState> build() {
    ref.onDispose(() {
      for (final t in _cancel.values) {
        t.cancel();
      }
    });
    unawaited(Future.microtask(refresh));
    return {
      for (final m in WhisperModelSpec.values)
        m: const ModelInstallState(ModelStatus.checking),
    };
  }

  void _set(WhisperModelSpec m, ModelInstallState s) {
    if (!ref.mounted) return;
    state = {...state, m: s};
  }

  Future<void> refresh() async {
    for (final m in WhisperModelSpec.values) {
      if (state[m]?.isBusy ?? false) continue;
      try {
        if (await _store.isInstalled(m)) {
          _set(m, const ModelInstallState(ModelStatus.installed));
        } else {
          final part = await _store.partialBytes(m);
          _set(
            m,
            ModelInstallState(
              part > 0 ? ModelStatus.partial : ModelStatus.notInstalled,
              partialBytes: part,
              progress: part / _store.sizeOf(m),
            ),
          );
        }
      } catch (_) {
        _set(m, const ModelInstallState(ModelStatus.notInstalled));
      }
    }
  }

  /// Starts or resumes a download. Completes when the model is installed
  /// or the download failed/was cancelled (state carries the outcome).
  Future<bool> download(WhisperModelSpec m) async {
    if (state[m]?.isBusy ?? false) return false;
    final token = CancelToken();
    _cancel[m] = token;
    _set(
      m,
      ModelInstallState(
        ModelStatus.downloading,
        progress: state[m]?.progress ?? 0,
      ),
    );
    try {
      await for (final p in _store.download(m, cancel: token)) {
        _set(
          m,
          p.received >= p.total
              ? const ModelInstallState(ModelStatus.verifying, progress: 1)
              : ModelInstallState(
                  ModelStatus.downloading,
                  progress: p.fraction,
                ),
        );
      }
      _set(m, const ModelInstallState(ModelStatus.installed));
      return true;
    } on ModelStoreException catch (e) {
      final part = await _store.partialBytes(m);
      _set(
        m,
        e.kind == ModelErrorKind.cancelled
            ? ModelInstallState(
                part > 0 ? ModelStatus.partial : ModelStatus.notInstalled,
                partialBytes: part,
                progress: part / _store.sizeOf(m),
              )
            : ModelInstallState(
                ModelStatus.failed,
                error: e.kind,
                partialBytes: part,
                progress: part / _store.sizeOf(m),
              ),
      );
      return false;
    } finally {
      _cancel.remove(m);
    }
  }

  void cancel(WhisperModelSpec m) => _cancel[m]?.cancel();

  Future<void> delete(WhisperModelSpec m) async {
    cancel(m);
    await ref.read(offlineTranscriptionProvider).releaseModel();
    await _store.delete(m);
    _set(m, const ModelInstallState(ModelStatus.notInstalled));
  }

  /// Full SHA-256 re-check. A corrupted file is removed.
  Future<bool> verify(WhisperModelSpec m) async {
    _set(m, const ModelInstallState(ModelStatus.verifying, progress: 1));
    final ok = await _store.verify(m);
    _set(
      m,
      ok
          ? const ModelInstallState(ModelStatus.installed)
          : const ModelInstallState(
              ModelStatus.failed,
              error: ModelErrorKind.integrity,
            ),
    );
    return ok;
  }
}
