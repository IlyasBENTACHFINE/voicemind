import 'dart:async';

import 'package:app_settings/app_settings.dart' as os_settings;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/plan_limits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/haptics.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/voice_widgets.dart';
import '../../subscriptions/data/entitlement_repository.dart';
import '../data/audio_recorder_service.dart';
import '../../transcription/data/transcription_providers.dart';
import '../../transcription/domain/transcription_models.dart';
import '../data/capture_repository.dart';

enum RecView {
  starting,
  permissionDenied,
  limitReached,
  recording,
  paused,
  saving,
}

class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({super.key});

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen> {
  late final AudioRecorderService _rec;
  RecView _view = RecView.starting;
  final List<double> _samples = [];
  StreamSubscription<double>? _ampSub;
  StreamSubscription<RecorderPhase>? _phaseSub;
  Timer? _ticker;
  final _watch = Stopwatch();
  int _maxSeconds = PlanLimits.free.maxRecordingSeconds;
  String? _path;
  bool _userPaused = false;

  @override
  void initState() {
    super.initState();
    _rec = ref.read(audioRecorderServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ampSub?.cancel();
    _phaseSub?.cancel();
    if (_view == RecView.recording || _view == RecView.paused) {
      unawaited(_rec.cancel());
    }
    super.dispose();
  }

  Future<void> _begin() async {
    final config = ref.read(appConfigProvider);
    final ent = await ref.read(entitlementsProvider.future);
    _maxSeconds = ent.limits.maxRecordingSeconds;
    if (!mounted) return;
    if (config.hasBackend &&
        ent.source == 'server' &&
        ent.recordingsLeft <= 0) {
      setState(() => _view = RecView.limitReached);
      return;
    }
    final stt = ref.read(sttPrefsProvider);
    final onDevice = stt.engine == TranscriptionEngine.offline;
    // The cloud notice is only relevant when audio will be uploaded.
    if (config.hasBackend &&
        !onDevice &&
        !ref.read(settingsProvider).cloudNoticeAccepted) {
      final ok = await _showCloudNotice();
      if (!ok) {
        if (mounted) context.pop();
        return;
      }
    }
    if (!await _rec.hasPermission()) {
      if (mounted) setState(() => _view = RecView.permissionDenied);
      return;
    }
    try {
      _path = await _rec.start(
        format: onDevice
            ? CaptureAudioFormat.wavPcm16k
            : CaptureAudioFormat.aac,
      );
    } catch (_) {
      if (mounted) setState(() => _view = RecView.permissionDenied);
      return;
    }
    unawaited(ref.read(analyticsProvider).log(AnalyticsEvent.captureStarted));
    Haptics.medium();
    _watch.start();
    _ampSub = _rec.amplitude().listen((v) {
      if (!mounted || _view != RecView.recording) return;
      setState(() {
        _samples.add(v);
        if (_samples.length > 240) {
          _samples.removeRange(0, _samples.length - 240);
        }
      });
    });
    _phaseSub = _rec.phases().listen((p) {
      // OS-driven pause (call, Siri, another app took the microphone).
      if (p == RecorderPhase.paused &&
          _view == RecView.recording &&
          !_userPaused) {
        _watch.stop();
        setState(() => _view = RecView.paused);
        if (mounted) showSnack(context, context.l10n.recordingInterrupted);
      }
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      if (_watch.elapsed.inSeconds >= _maxSeconds &&
          _view == RecView.recording) {
        showSnack(context, context.l10n.recordingMaxReached);
        _stop();
        return;
      }
      setState(() {});
    });
    setState(() => _view = RecView.recording);
  }

  Future<bool> _showCloudNotice() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_outline_rounded),
        title: Text(l.privacy),
        content: Text(l.cloudProcessingNotice),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.continueLabel),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(settingsProvider.notifier).acceptCloudNotice();
    }
    return ok == true;
  }

  Future<void> _togglePause() async {
    Haptics.light();
    if (_view == RecView.recording) {
      _userPaused = true;
      await _rec.pause();
      _watch.stop();
      setState(() => _view = RecView.paused);
    } else if (_view == RecView.paused) {
      _userPaused = false;
      await _rec.resume();
      _watch.start();
      setState(() => _view = RecView.recording);
    }
  }

  Future<void> _stop() async {
    if (_view != RecView.recording && _view != RecView.paused) return;
    _ticker?.cancel();
    _watch.stop();
    setState(() => _view = RecView.saving);
    final path = await _rec.stop() ?? _path;
    final ms = _watch.elapsedMilliseconds;
    if (!mounted) return;
    if (path == null || ms < AppConstants.minRecordingMs) {
      showSnack(context, context.l10n.recordingTooShort);
      context.pop();
      return;
    }
    Haptics.success();
    final id = await ref
        .read(captureRepositoryProvider)
        .create(
          inputType: 'voice',
          audioPath: path,
          durationMs: ms,
          timezone: ref.read(timezoneNameProvider),
        );
    unawaited(
      ref.read(analyticsProvider).log(AnalyticsEvent.captureCompleted, {
        'duration_s': ms ~/ 1000,
      }),
    );
    if (mounted) context.pushReplacement(Routes.process(id));
  }

  Future<void> _cancel() async {
    final l = context.l10n;
    if (_watch.elapsed.inSeconds >= 3) {
      final ok = await confirmDialog(
        context,
        title: l.discardRecordingTitle,
        confirmLabel: l.recordingCancel,
        destructive: true,
      );
      if (!ok) return;
    }
    _ticker?.cancel();
    await _rec.cancel();
    _view = RecView.starting;
    if (mounted) context.pop();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: _view != RecView.recording && _view != RecView.paused,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: l.recordingCancel,
            onPressed: _cancel,
          ),
          title: Text(l.recordingTitle),
          actions: [
            TextButton.icon(
              onPressed: () => context.pushReplacement(Routes.type),
              icon: const Icon(Icons.keyboard_rounded),
              label: Text(l.quickType),
            ),
          ],
        ),
        body: SafeArea(
          child: ConstrainedContent(
            maxWidth: 560,
            child: switch (_view) {
              RecView.permissionDenied => EmptyState(
                icon: Icons.mic_off_rounded,
                message: '${l.micPermissionTitle}\n\n${l.micPermissionBody}',
                action: l.openSettings,
                onAction: () => os_settings.AppSettings.openAppSettings(),
              ),
              RecView.limitReached => EmptyState(
                icon: Icons.hourglass_empty_rounded,
                message: l.recordingLimitReached,
                action: l.premium,
                onAction: () => context.pushReplacement(Routes.paywall),
              ),
              RecView.starting || RecView.saving => const Center(
                child: CircularProgressIndicator(),
              ),
              _ => _buildRecorder(context, l, t),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRecorder(BuildContext context, AppLocalizations l, TextTheme t) {
    final paused = _view == RecView.paused;
    final elapsed = _watch.elapsed;
    final remaining = _maxSeconds - elapsed.inSeconds;
    final level = _samples.isEmpty || paused ? 0.0 : _samples.last;
    return Column(
      children: [
        const SizedBox(height: Space.xl),
        Text(
          paused ? l.recordingPaused : l.recordingListening,
          style: t.titleMedium?.copyWith(
            color: paused ? AppColors.warning : AppColors.primary,
          ),
        ),
        const SizedBox(height: Space.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            _fmt(elapsed),
            style: t.displaySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          l.recordingMax(_fmt(Duration(seconds: _maxSeconds))),
          style: t.bodySmall?.copyWith(
            color: remaining <= 10 ? AppColors.danger : null,
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: LiveWaveform(samples: List.of(_samples), paused: paused),
        ),
        const SizedBox(height: Space.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            l.recordingHint,
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _RoundAction(
              icon: Icons.delete_outline_rounded,
              label: l.recordingCancel,
              onTap: _cancel,
            ),
            MicButton(
              semanticLabel: l.recordingStop,
              active: !paused,
              level: level,
              icon: Icons.stop_rounded,
              onPressed: _stop,
            ),
            _RoundAction(
              icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              label: paused ? l.recordingResume : l.recordingPause,
              onTap: _togglePause,
            ),
          ],
        ),
        const SizedBox(height: Space.xxl),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton.filledTonal(
        iconSize: 28,
        padding: const EdgeInsets.all(14),
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon),
      ),
      const SizedBox(height: 6),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}
