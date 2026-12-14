import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../data/transcription_providers.dart';
import '../domain/transcription_models.dart';
import 'model_download.dart';

final _storageUsedProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(modelInstallProvider); // refresh when models change
  return ref.read(modelStoreProvider).installedBytes();
});

class TranscriptionSettingsScreen extends ConsumerWidget {
  const TranscriptionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final prefs = ref.watch(sttPrefsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final models = ref.watch(modelInstallProvider);
    final supported = ref
        .watch(offlineTranscriptionProvider)
        .isPlatformSupported;
    final used = ref.watch(_storageUsedProvider).value;

    Widget group(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(child: Column(children: children)),
        ),
      ],
    );

    final languages = [
      for (final s in const [
        SpeechLanguage.en,
        SpeechLanguage.fr,
        SpeechLanguage.ar,
        SpeechLanguage.es,
        SpeechLanguage.darija,
        SpeechLanguage.mixed,
      ])
        (s, speechLanguageLabel(l, s)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.transcriptionSettings)),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            group(l.transcriptionSettings, [
              RadioGroup<TranscriptionEngine>(
                groupValue: prefs.engine,
                onChanged: (v) {
                  if (v != null) ctrl.setSttEngine(v.name);
                },
                child: Column(
                  children: [
                    RadioListTile<TranscriptionEngine>(
                      value: TranscriptionEngine.offline,
                      enabled: supported,
                      secondary: const Icon(Icons.phone_iphone_rounded),
                      title: Text(l.engineOffline),
                      subtitle: Text(
                        supported
                            ? l.engineOfflineBody
                            : l.sttDeviceUnsupported,
                      ),
                    ),
                    RadioListTile<TranscriptionEngine>(
                      value: TranscriptionEngine.cloud,
                      enabled: prefs.cloudAvailable,
                      secondary: const Icon(Icons.cloud_outlined),
                      title: Text(l.engineCloud),
                      subtitle: Text(
                        prefs.cloudAvailable
                            ? l.engineCloudBody
                            : l.engineCloudUnavailable,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_rounded),
                title: Text(l.manualFallbackNote),
                dense: true,
              ),
            ]),
            group(l.spokenLanguage, [
              SwitchListTile(
                secondary: const Icon(Icons.translate_rounded),
                title: Text(l.autoDetectLanguage),
                subtitle: Text(l.autoDetectLanguageBody),
                value: prefs.autoDetect,
                onChanged: (v) => ctrl.setSttLanguage(
                  v ? SpeechLanguage.auto.name : _defaultLanguage(context).name,
                ),
              ),
              if (prefs.autoDetect)
                ListTile(
                  key: const Key('autoDetectArabicTip'),
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(l.autoDetectArabicTip),
                  dense: true,
                ),
              if (!prefs.autoDetect)
                RadioGroup<SpeechLanguage>(
                  groupValue: prefs.language,
                  onChanged: (v) {
                    if (v != null) ctrl.setSttLanguage(v.name);
                  },
                  child: Column(
                    children: [
                      for (final (lang, label) in languages)
                        RadioListTile<SpeechLanguage>(
                          value: lang,
                          title: Text(label),
                        ),
                    ],
                  ),
                ),
              if (prefs.language.isExperimental)
                ListTile(
                  leading: const Icon(
                    Icons.science_outlined,
                    color: AppColors.warning,
                  ),
                  title: Text(l.experimentalSttNote),
                ),
            ]),
            group(l.speechModel, [
              for (final m in WhisperModelSpec.values)
                _ModelTile(
                  model: m,
                  selected: prefs.model == m,
                  state: models[m]!,
                  onSelect: () => ctrl.setSttModel(m.id),
                ),
            ]),
            group(l.modelStorage, [
              ListTile(
                leading: const Icon(Icons.sd_storage_outlined),
                title: Text(
                  l.storageUsed(((used ?? 0) / (1024 * 1024)).round()),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  static SpeechLanguage _defaultLanguage(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'fr' => SpeechLanguage.fr,
        'ar' => SpeechLanguage.ar,
        'es' => SpeechLanguage.es,
        _ => SpeechLanguage.en,
      };
}

class _ModelTile extends ConsumerWidget {
  // Large models are gated on the device's physical memory.
  const _ModelTile({
    required this.model,
    required this.selected,
    required this.state,
    required this.onSelect,
  });

  final WhisperModelSpec model;
  final bool selected;
  final ModelInstallState state;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ctrl = ref.read(modelInstallProvider.notifier);
    final installed = state.status == ModelStatus.installed;
    final ram = ref.watch(deviceRamProvider);
    final fits =
        model.minDeviceRamMb == 0 ||
        ram.hasValue && model.supportedOn(ram.value);
    final status = switch (state.status) {
      ModelStatus.installed => l.modelInstalled,
      ModelStatus.partial => l.modelPartial((state.progress * 100).floor()),
      ModelStatus.failed => modelErrorText(l, state.error),
      ModelStatus.checking => '…',
      _ => l.modelNotInstalled,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modelLabel(l, model),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      l.modelSizeInfo(model.sizeMb, model.approxRamMb),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (!fits)
                      Text(
                        l.modelNeedsRam((model.minDeviceRamMb / 1024).ceil()),
                        key: Key('modelUnsupported_${model.id}'),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.warning),
                      ),
                    if (!state.isBusy)
                      Text(
                        selected && installed ? l.modelInUse : status,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: state.status == ModelStatus.failed
                              ? AppColors.danger
                              : installed
                              ? AppColors.accent
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (state.isBusy)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ModelProgress(model: model),
            )
          else
            Wrap(
              spacing: 8,
              children: [
                if (!selected && fits)
                  TextButton(onPressed: onSelect, child: Text(l.useModel)),
                if (!installed && fits)
                  FilledButton.tonal(
                    onPressed: state.status == ModelStatus.checking
                        ? null
                        : () => state.status == ModelStatus.partial
                              ? ctrl.download(model)
                              : confirmAndDownloadModel(context, ref, model),
                    child: Text(
                      state.status == ModelStatus.partial ||
                              state.status == ModelStatus.failed &&
                                  state.partialBytes > 0
                          ? l.resume
                          : l.download,
                    ),
                  ),
                if (installed) ...[
                  TextButton(
                    onPressed: () async {
                      final ok = await ctrl.verify(model);
                      if (context.mounted) {
                        showSnack(
                          context,
                          ok ? l.modelVerified : l.modelCorrupt,
                        );
                      }
                    },
                    child: Text(l.verifyModel),
                  ),
                  TextButton(
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: l.redownloadModel,
                        body: l.deleteModelConfirm(model.id),
                        confirmLabel: l.redownloadModel,
                      );
                      if (!ok) return;
                      await ctrl.delete(model);
                      if (context.mounted) {
                        await confirmAndDownloadModel(context, ref, model);
                      }
                    },
                    child: Text(l.redownloadModel),
                  ),
                ],
                if (installed || state.partialBytes > 0)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: l.delete,
                        body: l.deleteModelConfirm(model.id),
                        destructive: true,
                        confirmLabel: l.delete,
                      );
                      if (ok) await ctrl.delete(model);
                    },
                    child: Text(l.delete),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
