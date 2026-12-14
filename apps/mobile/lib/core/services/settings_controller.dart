import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences persisted locally (non-sensitive).
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.localeCode,
    this.onboardingDone = false,
    this.authChoiceMade = false,
    this.analyticsEnabled = false,
    this.audioRetention = false,
    this.displayName = '',
    this.cloudNoticeAccepted = false,
    this.lastSyncAt,
    this.demoProOverride = false,
    this.sttEngine,
    this.sttModel = 'tiny',
    this.sttLanguage = 'auto',
  });

  final ThemeMode themeMode;
  final String? localeCode; // null = follow system
  final bool onboardingDone;
  final bool authChoiceMade; // user picked sign in or guest
  final bool analyticsEnabled; // opt-in, default off
  final bool audioRetention; // default off: raw audio deleted after processing
  final String displayName;
  final bool cloudNoticeAccepted;
  final DateTime? lastSyncAt;

  /// DEBUG/DEMO ONLY: lets developers preview Pro UI without a backend.
  /// Never honored when a backend is configured (server is authoritative).
  final bool demoProOverride;

  /// Speech-to-text engine name (`offline` | `cloud`); null = build default.
  final String? sttEngine;

  /// Whisper model id for on-device transcription (`tiny` | `base`).
  final String sttModel;

  /// SpeechLanguage name; `auto` = automatic language detection.
  final String sttLanguage;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? Function()? localeCode,
    bool? onboardingDone,
    bool? authChoiceMade,
    bool? analyticsEnabled,
    bool? audioRetention,
    String? displayName,
    bool? cloudNoticeAccepted,
    DateTime? Function()? lastSyncAt,
    bool? demoProOverride,
    String? Function()? sttEngine,
    String? sttModel,
    String? sttLanguage,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    localeCode: localeCode != null ? localeCode() : this.localeCode,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    authChoiceMade: authChoiceMade ?? this.authChoiceMade,
    analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
    audioRetention: audioRetention ?? this.audioRetention,
    displayName: displayName ?? this.displayName,
    cloudNoticeAccepted: cloudNoticeAccepted ?? this.cloudNoticeAccepted,
    lastSyncAt: lastSyncAt != null ? lastSyncAt() : this.lastSyncAt,
    demoProOverride: demoProOverride ?? this.demoProOverride,
    sttEngine: sttEngine != null ? sttEngine() : this.sttEngine,
    sttModel: sttModel ?? this.sttModel,
    sttLanguage: sttLanguage ?? this.sttLanguage,
  );
}

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in bootstrap'),
);

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  SharedPreferences get _p => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    final sync = p.getInt('lastSyncAt');
    return AppSettings(
      themeMode: ThemeMode.values[p.getInt('themeMode') ?? 0],
      localeCode: p.getString('locale'),
      onboardingDone: p.getBool('onboardingDone') ?? false,
      authChoiceMade: p.getBool('authChoiceMade') ?? false,
      analyticsEnabled: p.getBool('analyticsEnabled') ?? false,
      audioRetention: p.getBool('audioRetention') ?? false,
      displayName: p.getString('displayName') ?? '',
      cloudNoticeAccepted: p.getBool('cloudNoticeAccepted') ?? false,
      lastSyncAt: sync == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(sync),
      demoProOverride: p.getBool('demoProOverride') ?? false,
      sttEngine: p.getString('sttEngine'),
      sttModel: p.getString('sttModel') ?? 'tiny',
      sttLanguage: p.getString('sttLanguage') ?? 'auto',
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _p.setInt('themeMode', mode.index);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setLocale(String? code) async {
    code == null
        ? await _p.remove('locale')
        : await _p.setString('locale', code);
    state = state.copyWith(localeCode: () => code);
  }

  Future<void> completeOnboarding() async {
    await _p.setBool('onboardingDone', true);
    state = state.copyWith(onboardingDone: true);
  }

  Future<void> setAuthChoiceMade(bool v) async {
    await _p.setBool('authChoiceMade', v);
    state = state.copyWith(authChoiceMade: v);
  }

  Future<void> setAnalytics(bool v) async {
    await _p.setBool('analyticsEnabled', v);
    state = state.copyWith(analyticsEnabled: v);
  }

  Future<void> setAudioRetention(bool v) async {
    await _p.setBool('audioRetention', v);
    state = state.copyWith(audioRetention: v);
  }

  Future<void> setDisplayName(String v) async {
    await _p.setString('displayName', v.trim());
    state = state.copyWith(displayName: v.trim());
  }

  Future<void> acceptCloudNotice() async {
    await _p.setBool('cloudNoticeAccepted', true);
    state = state.copyWith(cloudNoticeAccepted: true);
  }

  Future<void> setLastSync(DateTime t) async {
    await _p.setInt('lastSyncAt', t.millisecondsSinceEpoch);
    state = state.copyWith(lastSyncAt: () => t);
  }

  Future<void> setDemoProOverride(bool v) async {
    await _p.setBool('demoProOverride', v);
    state = state.copyWith(demoProOverride: v);
  }

  Future<void> setSttEngine(String engine) async {
    await _p.setString('sttEngine', engine);
    state = state.copyWith(sttEngine: () => engine);
  }

  Future<void> setSttModel(String model) async {
    await _p.setString('sttModel', model);
    state = state.copyWith(sttModel: model);
  }

  Future<void> setSttLanguage(String language) async {
    await _p.setString('sttLanguage', language);
    state = state.copyWith(sttLanguage: language);
  }

  Future<void> resetAll() async {
    await _p.clear();
    state = build();
  }
}
