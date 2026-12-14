import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/failures.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../subscriptions/data/entitlement_repository.dart';
import '../../transcription/data/transcription_providers.dart';
import '../../transcription/domain/transcription_models.dart';
import '../../transcription/presentation/model_download.dart';
import '../data/capture_processor.dart';
import '../domain/extraction_models.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key, required this.captureId});
  final String captureId;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  StreamSubscription<ProcessingUpdate>? _sub;
  ProcStage _stage = ProcStage.preparing;
  double? _progress;
  ProcessingUpdate? _terminal;
  final _transcript = TextEditingController();

  /// Set once the on-device path is taken; switches the stage labels to
  /// loading model → transcribing → organizing → ready.
  bool _onDevice = false;

  /// Shown above the manual text field when the user chose to type.
  String? _manualReason;

  @override
  void initState() {
    super.initState();
    _onDevice =
        ref.read(sttPrefsProvider).engine == TranscriptionEngine.offline;
    _listen(ref.read(captureProcessorProvider).process(widget.captureId));
  }

  void _typeInstead(String reason) => setState(() {
    _manualReason = reason;
    _terminal = const NeedsTranscriptUpdate();
  });

  void _listen(Stream<ProcessingUpdate> s) {
    _sub?.cancel();
    setState(() {
      _terminal = null;
      _stage = ProcStage.preparing;
      _progress = null;
    });
    _sub = s.listen((u) async {
      if (!mounted) return;
      switch (u) {
        case StageUpdate(:final stage, :final progress):
          setState(() {
            if (stage == ProcStage.loadingModel) _onDevice = true;
            _stage = stage;
            _progress = progress;
          });
        case TranscriptReadyUpdate(:final transcript):
          Haptics.light();
          _transcript.text = transcript.text;
          setState(() {
            _onDevice = true;
            _terminal = u;
          });
        case ReadyUpdate(:final source):
          Haptics.success();
          unawaited(
            ref.read(analyticsProvider).log(AnalyticsEvent.captureProcessed, {
              'source': source.name,
            }),
          );
          ref.invalidate(entitlementsProvider);
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (mounted) context.pushReplacement(Routes.review(widget.captureId));
        default:
          setState(() => _terminal = u);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _transcript.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Each row lists the pipeline stages it represents.
    final stages = _onDevice
        ? [
            (
              const {ProcStage.preparing, ProcStage.loadingModel},
              l.procLoadingModel,
            ),
            (const {ProcStage.transcribing}, l.procTranscribingAudio),
            (
              const {ProcStage.understanding, ProcStage.organizing},
              l.procOrganizingThoughts,
            ),
            (const {ProcStage.ready}, l.procReady),
          ]
        : [
            (const {ProcStage.preparing}, l.procPreparing),
            (const {ProcStage.transcribing}, l.procTranscribing),
            (const {ProcStage.understanding}, l.procUnderstanding),
            (const {ProcStage.organizing}, l.procOrganizing),
            (const {ProcStage.ready}, l.procReady),
          ];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go(Routes.home),
        ),
      ),
      body: SafeArea(
        child: ConstrainedContent(
          maxWidth: 520,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _terminal == null
                ? _stagesView(stages)
                : _terminalView(_terminal!),
          ),
        ),
      ),
    );
  }

  Widget _stagesView(List<(Set<ProcStage>, String)> stages) {
    final t = Theme.of(context).textTheme;
    bool active(Set<ProcStage> r) => r.contains(_stage);
    bool done(Set<ProcStage> r) =>
        _stage == ProcStage.ready || r.every((x) => x.index < _stage.index);
    bool pending(Set<ProcStage> r) => r.every((x) => x.index > _stage.index);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in stages)
          Semantics(
            liveRegion: active(s.$1),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: done(s.$1)
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.accent,
                          )
                        : active(s.$1)
                        ? CircularProgressIndicator(
                            strokeWidth: 3,
                            value: _progress,
                          )
                        : Icon(
                            Icons.circle_outlined,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      s.$1.contains(ProcStage.transcribing) &&
                              _stage == ProcStage.transcribing &&
                              _progress != null
                          ? '${s.$2} · ${(_progress! * 100).round()}%'
                          : s.$2,
                      style: t.titleMedium?.copyWith(
                        color: pending(s.$1)
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _terminalView(ProcessingUpdate u) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final processor = ref.read(captureProcessorProvider);
    switch (u) {
      case NeedsTranscriptUpdate():
        return ListView(
          children: [
            const Icon(
              Icons.edit_note_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: Space.lg),
            Text(
              _manualReason ?? l.procNeedsTranscript,
              textAlign: TextAlign.center,
              style: t.bodyMedium,
            ),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _transcript,
              minLines: 4,
              maxLines: 8,
              autofocus: true,
              decoration: InputDecoration(hintText: l.manualHint),
            ),
            const SizedBox(height: Space.lg),
            FilledButton(
              onPressed: () {
                if (_transcript.text.trim().isEmpty) return;
                _listen(
                  processor.reprocessWithTranscript(
                    widget.captureId,
                    _transcript.text,
                  ),
                );
              },
              child: Text(l.organize),
            ),
          ],
        );
      case TranscriptReadyUpdate(:final transcript):
        return _transcriptView(transcript);
      case SttProblemUpdate(:final kind, :final model):
        return _sttProblemView(kind, model);
      case QueuedUpdate():
        return EmptyState(
          icon: Icons.cloud_queue_rounded,
          message: l.procQueuedOffline,
          action: l.done,
          onAction: () => context.go(Routes.home),
        );
      case FailedUpdate(:final failure):
        final quota = failure.kind == FailureKind.quotaExceeded;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyState(
              icon: quota
                  ? Icons.hourglass_empty_rounded
                  : Icons.error_outline_rounded,
              message: quota
                  ? l.recordingLimitReached
                  : failure.kind == FailureKind.offline
                  ? l.requiresConnection
                  : l.procFailed,
              action: quota ? l.premium : l.retry,
              onAction: quota
                  ? () => context.push(Routes.paywall)
                  : () => _listen(processor.process(widget.captureId)),
            ),
            // Typed text can always be organized on-device as a fallback.
            TextButton(
              onPressed: () => _listen(
                processor.process(widget.captureId, forceLocal: true),
              ),
              child: Text(l.localParserNotice, textAlign: TextAlign.center),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

extension on _ProcessingScreenState {
  Widget _transcriptView(OfflineTranscript tr) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final processor = ref.read(captureProcessorProvider);
    final lang = ref.read(sttPrefsProvider).language;
    return ListView(
      children: [
        const Icon(
          Icons.record_voice_over_outlined,
          size: 44,
          color: AppColors.primary,
        ),
        const SizedBox(height: Space.md),
        Text(
          l.transcriptReviewTitle,
          textAlign: TextAlign.center,
          style: t.titleLarge,
        ),
        const SizedBox(height: Space.sm),
        Text(
          l.transcriptReviewBody,
          textAlign: TextAlign.center,
          style: t.bodyMedium,
        ),
        const SizedBox(height: Space.lg),
        TextField(
          key: const Key('transcriptField'),
          controller: _transcript,
          minLines: 4,
          maxLines: 10,
          textDirection: _directionFor(_transcript.text),
          decoration: InputDecoration(hintText: l.manualHint),
        ),
        const SizedBox(height: Space.sm),
        Text(
          l.transcriptMeta(
            tr.model.id,
            (tr.elapsed.inMilliseconds / 1000).toStringAsFixed(1),
          ),
          style: t.bodySmall,
        ),
        if (lang.isExperimental) ...[
          const SizedBox(height: Space.sm),
          Text(
            l.experimentalSttNote,
            style: t.bodySmall?.copyWith(color: AppColors.warning),
          ),
        ],
        const SizedBox(height: Space.lg),
        FilledButton.icon(
          onPressed: () {
            if (_transcript.text.trim().isEmpty) return;
            _listen(
              processor.reprocessWithTranscript(
                widget.captureId,
                _transcript.text,
              ),
            );
          },
          icon: const Icon(Icons.auto_awesome_rounded),
          label: Text(l.organize),
        ),
        TextButton.icon(
          key: const Key('retranscribeButton'),
          onPressed: () => _chooseRetranscribeLanguage(tr),
          icon: const Icon(Icons.translate_rounded),
          label: Text(l.retranscribeIn),
        ),
        TextButton.icon(
          onPressed: () => context.pushReplacement(Routes.record),
          icon: const Icon(Icons.mic_rounded),
          label: Text(l.recordAgain),
        ),
      ],
    );
  }

  /// Lets the user force the spoken language when automatic detection (or
  /// the configured language) produced the wrong transcript, e.g. English
  /// text for Arabic speech.
  Future<void> _chooseRetranscribeLanguage(OfflineTranscript tr) async {
    final l = context.l10n;
    final options = [
      SpeechLanguage.ar,
      SpeechLanguage.darija,
      SpeechLanguage.fr,
      SpeechLanguage.en,
      SpeechLanguage.es,
    ].where((s) => s != tr.requested);
    final picked = await showModalBottomSheet<SpeechLanguage>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(l.retranscribeTitle)),
            for (final s in options)
              ListTile(
                key: Key('retranscribe_${s.name}'),
                title: Text(speechLanguageLabel(l, s)),
                onTap: () => Navigator.pop(ctx, s),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _listen(
      ref.read(captureProcessorProvider).retranscribe(widget.captureId, picked),
    );
  }

  Widget _sttProblemView(SttFailureKind kind, WhisperModelSpec model) {
    final l = context.l10n;
    final processor = ref.read(captureProcessorProvider);
    final message = switch (kind) {
      SttFailureKind.modelMissing => l.sttModelMissing(model.sizeMb),
      SttFailureKind.silence => l.sttSilence,
      SttFailureKind.emptyAudio => l.sttEmptyAudio,
      SttFailureKind.unsupportedDevice => l.sttUnsupported,
      SttFailureKind.failed => l.sttFailed,
    };
    final icon = switch (kind) {
      SttFailureKind.modelMissing => Icons.download_for_offline_outlined,
      SttFailureKind.silence => Icons.hearing_disabled_rounded,
      SttFailureKind.emptyAudio => Icons.mic_off_rounded,
      SttFailureKind.unsupportedDevice => Icons.phonelink_erase_rounded,
      SttFailureKind.failed => Icons.error_outline_rounded,
    };
    final busy = ref.watch(modelInstallProvider)[model]?.isBusy ?? false;
    return ListView(
      children: [
        const SizedBox(height: Space.xl),
        Icon(icon, size: 48, color: AppColors.primary),
        const SizedBox(height: Space.lg),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: Space.xl),
        if (kind == SttFailureKind.modelMissing) ...[
          if (busy)
            ModelProgress(model: model)
          else
            FilledButton.icon(
              onPressed: () async {
                final ok = await confirmAndDownloadModel(context, ref, model);
                if (ok && mounted) {
                  _listen(processor.process(widget.captureId));
                }
              },
              icon: const Icon(Icons.download_rounded),
              label: Text(l.downloadModel),
            ),
        ],
        if (kind == SttFailureKind.failed)
          FilledButton.icon(
            onPressed: () => _listen(processor.process(widget.captureId)),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l.retry),
          ),
        if (kind == SttFailureKind.silence || kind == SttFailureKind.emptyAudio)
          FilledButton.icon(
            onPressed: () => context.pushReplacement(Routes.record),
            icon: const Icon(Icons.mic_rounded),
            label: Text(l.recordAgain),
          ),
        const SizedBox(height: Space.sm),
        OutlinedButton.icon(
          onPressed: () => _typeInstead(l.manualFallbackNote),
          icon: const Icon(Icons.keyboard_rounded),
          label: Text(l.typeInstead),
        ),
        TextButton(
          onPressed: () => context.push(Routes.transcriptionSettings),
          child: Text(l.transcriptionSettings),
        ),
      ],
    );
  }

  static TextDirection _directionFor(String s) =>
      RegExp(r'^[^A-Za-z]*[\u0600-\u06FF]').hasMatch(s)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

/// Exposed for tests: maps a source to its user-facing disclosure.
String sourceDisclosure(AppLocalizations l, ExtractionSource s) =>
    s == ExtractionSource.localParser ? l.localParserNotice : '';
