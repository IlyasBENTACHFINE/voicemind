/// Client-side DEFAULT plan limits, used only for UI hints and demo mode.
///
/// The authoritative limits live server-side in `public.plans` and are
/// enforced by the `process-capture` Edge Function. The client refreshes
/// them from `get_my_entitlements()` when a backend is configured.
class PlanLimits {
  const PlanLimits({
    required this.plan,
    required this.monthlyRecordings,
    required this.maxRecordingSeconds,
    required this.monthlyAudioMinutes,
    required this.cloudSync,
    required this.pdfExport,
    required this.advancedStats,
  });

  final String plan;
  final int monthlyRecordings;
  final int maxRecordingSeconds;
  final int monthlyAudioMinutes;
  final bool cloudSync;
  final bool pdfExport;
  final bool advancedStats;

  bool get isPro => plan == 'pro';

  static const free = PlanLimits(
    plan: 'free',
    monthlyRecordings: 10,
    maxRecordingSeconds: 60,
    monthlyAudioMinutes: 10,
    cloudSync: false,
    pdfExport: false,
    advancedStats: false,
  );

  static const pro = PlanLimits(
    plan: 'pro',
    monthlyRecordings: 300,
    maxRecordingSeconds: 300,
    monthlyAudioMinutes: 600,
    cloudSync: true,
    pdfExport: true,
    advancedStats: true,
  );

  factory PlanLimits.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'] as String? ?? 'free';
    final base = plan == 'pro' ? pro : free;
    return PlanLimits(
      plan: plan,
      monthlyRecordings:
          (json['monthly_recordings'] as num?)?.toInt() ??
          base.monthlyRecordings,
      maxRecordingSeconds:
          (json['max_recording_seconds'] as num?)?.toInt() ??
          base.maxRecordingSeconds,
      monthlyAudioMinutes:
          (json['monthly_audio_minutes'] as num?)?.toInt() ??
          base.monthlyAudioMinutes,
      cloudSync: json['cloud_sync'] as bool? ?? base.cloudSync,
      pdfExport: json['pdf_export'] as bool? ?? base.pdfExport,
      advancedStats: json['advanced_stats'] as bool? ?? base.advancedStats,
    );
  }
}

class AppConstants {
  static const minRecordingMs = 800;
  static const maxManualInputChars = 8000;
  static const amplitudeSampleMs = 60;
  static const waveformBars = 48;
}
