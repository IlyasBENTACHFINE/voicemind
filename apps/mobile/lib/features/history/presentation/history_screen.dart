import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../ai_processing/domain/extraction_models.dart';
import '../../recording/data/capture_repository.dart';

final _historyProvider = StreamProvider.autoDispose<List<CaptureRow>>(
  (ref) => ref.watch(captureRepositoryProvider).watchAll(),
);
final _captureProvider = StreamProvider.autoDispose.family<CaptureRow?, String>(
  (ref, id) => ref.watch(captureRepositoryProvider).watchById(id),
);

String captureStatusLabel(AppLocalizations l, String s) => switch (s) {
  CaptureStatus.queued => l.statusQueued,
  CaptureStatus.needsTranscript => l.statusNeedsTranscript,
  CaptureStatus.processing || CaptureStatus.recorded => l.statusProcessing,
  CaptureStatus.review => l.statusReview,
  CaptureStatus.transcribed => l.statusTranscribed,
  CaptureStatus.done => l.statusDone,
  _ => l.statusFailed,
};

Color captureStatusColor(String s) => switch (s) {
  CaptureStatus.done => AppColors.accent,
  CaptureStatus.review || CaptureStatus.transcribed => AppColors.primary,
  CaptureStatus.failed => AppColors.danger,
  _ => AppColors.warning,
};

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rows = ref.watch(_historyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.historyTitle)),
      body: ConstrainedContent(
        child: rows.when(
          loading: () => const SkeletonList(),
          error: (_, _) => const ErrorState(),
          data: (list) => list.isEmpty
              ? EmptyState(
                  icon: Icons.graphic_eq_rounded,
                  message: l.historyEmpty,
                )
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => CaptureTile(capture: list[i]),
                ),
        ),
      ),
    );
  }
}

class CaptureTile extends StatelessWidget {
  const CaptureTile({super.key, required this.capture});
  final CaptureRow capture;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = capture;
    final voice = c.inputType == 'voice';
    final dur = Duration(milliseconds: c.durationMs);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Icon(
          voice ? Icons.graphic_eq_rounded : Icons.keyboard_rounded,
          color: AppColors.primary,
          size: 20,
        ),
      ),
      title: Text(
        c.transcript?.isNotEmpty == true
            ? c.transcript!
            : (voice ? l.inputVoice : l.inputText),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          DateFormat.MMMd(context.localeName).add_Hm().format(c.recordedAt),
          if (voice)
            '${dur.inMinutes}:${(dur.inSeconds % 60).toString().padLeft(2, '0')}',
        ].join(' · '),
      ),
      trailing: Pill(
        label: captureStatusLabel(l, c.status),
        color: captureStatusColor(c.status),
      ),
      onTap: () {
        if (c.status == CaptureStatus.review) {
          context.push(Routes.review(c.id));
        } else {
          context.push(Routes.capture(c.id));
        }
      },
    );
  }
}

class CaptureDetailScreen extends ConsumerStatefulWidget {
  const CaptureDetailScreen({super.key, required this.captureId});
  final String captureId;

  @override
  ConsumerState<CaptureDetailScreen> createState() =>
      _CaptureDetailScreenState();
}

class _CaptureDetailScreenState extends ConsumerState<CaptureDetailScreen> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(String path) async {
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
    } else {
      await _player.play(DeviceFileSource(path));
      setState(() => _playing = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = ref.watch(_captureProvider(widget.captureId)).value;
    if (c == null) {
      return Scaffold(appBar: AppBar(), body: const SkeletonList());
    }
    final repo = ref.read(captureRepositoryProvider);
    var items = <ExtractedItem>[];
    if (c.extractionJson != null) {
      try {
        items = ExtractionResult.fromJson(
          jsonDecode(c.extractionJson!) as Map<String, dynamic>,
        ).items;
      } catch (_) {}
    }
    final hasAudio = c.audioPath != null && File(c.audioPath!).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          DateFormat.yMMMd(context.localeName).add_Hm().format(c.recordedAt),
        ),
        actions: [
          IconButton(
            tooltip: l.deleteRecording,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: l.deleteRecording,
                destructive: true,
                confirmLabel: l.delete,
              );
              if (!ok) return;
              await repo.delete(c.id);
              if (context.mounted) context.pop();
            },
          ),
        ],
      ),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              children: [
                Pill(
                  label: captureStatusLabel(l, c.status),
                  color: captureStatusColor(c.status),
                ),
                Pill(
                  label: c.inputType == 'voice' ? l.inputVoice : l.inputText,
                ),
                if (c.language != null) Pill(label: c.language!.toUpperCase()),
              ],
            ),
            if (hasAudio) ...[
              const SizedBox(height: Space.lg),
              OutlinedButton.icon(
                onPressed: () => _togglePlay(c.audioPath!),
                icon: Icon(
                  _playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(_playing ? l.stopAudio : l.playAudio),
              ),
            ],
            SectionHeader(l.transcription),
            Text(c.transcript ?? '—', style: t.bodyLarge),
            if (items.isNotEmpty) ...[
              SectionHeader(l.extractedItems),
              for (final i in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    ItemVisuals.icon(i.type),
                    color: ItemVisuals.color(i.type),
                  ),
                  title: Text(i.title),
                  subtitle: Text(
                    [l.itemType(i.type), ?i.date, ?i.time].join(' · '),
                  ),
                ),
            ],
            const SizedBox(height: Space.xl),
            if (c.status != CaptureStatus.processing)
              FilledButton.tonalIcon(
                onPressed: () async {
                  await repo.rotateIdempotencyKey(c.id);
                  if (context.mounted) context.push(Routes.process(c.id));
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.reprocess),
              ),
          ],
        ),
      ),
    );
  }
}
