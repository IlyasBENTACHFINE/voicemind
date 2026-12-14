import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/common.dart';
import '../data/model_store.dart';
import '../data/transcription_providers.dart';
import '../domain/transcription_models.dart';

String modelLabel(AppLocalizations l, WhisperModelSpec m) => switch (m) {
  WhisperModelSpec.tiny => l.modelTiny,
  WhisperModelSpec.base => l.modelBase,
  WhisperModelSpec.small => l.modelSmall,
};

/// Display name of a spoken-language setting.
String speechLanguageLabel(AppLocalizations l, SpeechLanguage s) => switch (s) {
  SpeechLanguage.auto => l.autoDetectLanguage,
  SpeechLanguage.en => 'English',
  SpeechLanguage.fr => 'Français',
  SpeechLanguage.ar => 'العربية',
  SpeechLanguage.es => 'Español',
  SpeechLanguage.darija => l.langDarija,
  SpeechLanguage.mixed => l.langMixed,
};

String modelErrorText(AppLocalizations l, ModelErrorKind? e) => switch (e) {
  ModelErrorKind.network => l.modelErrNetwork,
  ModelErrorKind.insufficientStorage => l.modelErrStorage,
  ModelErrorKind.integrity => l.modelErrIntegrity,
  _ => l.modelErrUnknown,
};

/// Asks for explicit consent (size, source, on-device storage), then starts
/// the download. Returns true once the model is installed.
Future<bool> confirmAndDownloadModel(
  BuildContext context,
  WidgetRef ref,
  WhisperModelSpec m,
) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.download_for_offline_outlined),
      title: Text(l.modelDownloadTitle),
      content: Text(
        m.isLarge
            ? '${l.modelDownloadBody(m.id, m.sizeMb)}\n\n'
                  '${l.modelLargeWarning(m.sizeMb, m.approxRamMb)}'
            : l.modelDownloadBody(m.id, m.sizeMb),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.download),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  final done = await ref.read(modelInstallProvider.notifier).download(m);
  if (!done && context.mounted) {
    final s = ref.read(modelInstallProvider)[m];
    if (s?.status == ModelStatus.failed) {
      showSnack(context, modelErrorText(l, s?.error));
    }
  }
  return done;
}

/// Progress row shown while a model downloads (used in settings and on the
/// processing screen).
class ModelProgress extends ConsumerWidget {
  const ModelProgress({super.key, required this.model});
  final WhisperModelSpec model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(modelInstallProvider)[model];
    if (s == null || !s.isBusy) return const SizedBox.shrink();
    final pct = (s.progress * 100).floor();
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: s.status == ModelStatus.verifying ? null : s.progress,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.status == ModelStatus.verifying
                      ? l.modelVerifying
                      : l.modelDownloading(pct),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (s.status == ModelStatus.downloading)
                TextButton(
                  onPressed: () =>
                      ref.read(modelInstallProvider.notifier).cancel(model),
                  child: Text(l.cancel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
