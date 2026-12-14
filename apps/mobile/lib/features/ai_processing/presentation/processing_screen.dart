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

  @override
  void initState() {
    super.initState();
    _listen(ref.read(captureProcessorProvider).process(widget.captureId));
  }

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
            _stage = stage;
            _progress = progress;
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
    final stages = [
      (ProcStage.preparing, l.procPreparing),
      (ProcStage.transcribing, l.procTranscribing),
      (ProcStage.understanding, l.procUnderstanding),
      (ProcStage.organizing, l.procOrganizing),
      (ProcStage.ready, l.procReady),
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

  Widget _stagesView(List<(ProcStage, String)> stages) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in stages)
          Semantics(
            liveRegion: s.$1 == _stage,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child:
                        s.$1.index < _stage.index || _stage == ProcStage.ready
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.accent,
                          )
                        : s.$1 == _stage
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
                      s.$1 == ProcStage.transcribing &&
                              s.$1 == _stage &&
                              _progress != null
                          ? '${s.$2} · ${(_progress! * 100).round()}%'
                          : s.$2,
                      style: t.titleMedium?.copyWith(
                        color: s.$1.index > _stage.index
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
              l.procNeedsTranscript,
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

/// Exposed for tests: maps a source to its user-facing disclosure.
String sourceDisclosure(AppLocalizations l, ExtractionSource s) =>
    s == ExtractionSource.localParser ? l.localParserNotice : '';
