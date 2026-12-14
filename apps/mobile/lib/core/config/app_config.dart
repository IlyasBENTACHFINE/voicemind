/// Build-time configuration injected with `--dart-define` or
/// `--dart-define-from-file=config/dev.json`.
///
/// Only PUBLIC values belong here (Supabase anon key, RevenueCat public SDK
/// keys, Firebase client options). Private secrets (AI provider keys,
/// Supabase service-role key, RevenueCat secret key, webhook secrets) live
/// exclusively in Supabase Edge Function secrets.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.revenueCatAppleKey,
    required this.revenueCatGoogleKey,
    required this.firebaseEnabled,
    required this.environment,
    required this.privacyPolicyUrl,
    required this.termsUrl,
    required this.supportEmail,
    required this.entitlementId,
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    // Supabase "publishable" key (formerly "anon" key) — both accepted.
    supabaseAnonKey: String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
    ),
    revenueCatAppleKey: String.fromEnvironment('REVENUECAT_APPLE_KEY'),
    revenueCatGoogleKey: String.fromEnvironment('REVENUECAT_GOOGLE_KEY'),
    firebaseEnabled: bool.fromEnvironment('FIREBASE_ENABLED'),
    environment: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
    privacyPolicyUrl: String.fromEnvironment(
      'PRIVACY_URL',
      defaultValue: 'https://voicemind.app/privacy',
    ),
    termsUrl: String.fromEnvironment(
      'TERMS_URL',
      defaultValue: 'https://voicemind.app/terms',
    ),
    supportEmail: String.fromEnvironment(
      'SUPPORT_EMAIL',
      defaultValue: 'support@voicemind.app',
    ),
    entitlementId: String.fromEnvironment(
      'REVENUECAT_ENTITLEMENT',
      defaultValue: 'pro',
    ),
  );

  /// Config used by tests and demo builds: no external services.
  static const demo = AppConfig(
    supabaseUrl: '',
    supabaseAnonKey: '',
    revenueCatAppleKey: '',
    revenueCatGoogleKey: '',
    firebaseEnabled: false,
    environment: 'test',
    privacyPolicyUrl: 'https://voicemind.app/privacy',
    termsUrl: 'https://voicemind.app/terms',
    supportEmail: 'support@voicemind.app',
    entitlementId: 'pro',
  );

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String revenueCatAppleKey;
  final String revenueCatGoogleKey;
  final bool firebaseEnabled;
  final String environment;
  final String privacyPolicyUrl;
  final String termsUrl;
  final String supportEmail;
  final String entitlementId;

  bool get hasBackend => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  bool get hasBilling =>
      revenueCatAppleKey.isNotEmpty || revenueCatGoogleKey.isNotEmpty;

  /// Demo mode = no backend configured. The app is fully usable locally;
  /// cloud AI, accounts, sync and purchases are visibly unavailable.
  bool get isDemo => !hasBackend;

  bool get isProduction => environment == 'prod';

  String functionUrl(String name) => '$supabaseUrl/functions/v1/$name';
}
