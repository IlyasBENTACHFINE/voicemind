import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/l10n.dart';
import 'core/routing/app_router.dart';
import 'core/services/settings_controller.dart';
import 'core/security/log_redactor.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/data/auth_repository.dart';
import 'features/subscriptions/data/billing_service.dart';
import 'features/subscriptions/data/entitlement_repository.dart';
import 'features/transcription/data/transcription_providers.dart';

/// Keeps the billing identity in step with the signed-in account, including
/// a session restored at launch. Guests stay anonymous (cloud features need an
/// account). Pending identities are applied once billing is configured.
final billingIdentitySyncProvider = Provider<void>((ref) {
  final user = ref.watch(currentUserProvider);
  final id = user == null || user.isAnonymous ? null : user.id;
  unawaited(
    ref.read(billingServiceProvider).identify(id).catchError((Object e) {
      LogRedactor.log('billing identify failed: $e');
    }),
  );
  Future.microtask(() => ref.invalidate(entitlementsProvider));
});

/// Frees the resident Whisper model (≈ 270–390 MB) when the app leaves the
/// foreground, so VoiceMind does not hold that memory in the background.
final sttLifecycleProvider = Provider<void>((ref) {
  final listener = AppLifecycleListener(
    onHide: () =>
        unawaited(ref.read(offlineTranscriptionProvider).releaseModel()),
  );
  ref.onDispose(listener.dispose);
});

class VoiceMindApp extends ConsumerWidget {
  const VoiceMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsProvider);
    ref.watch(billingIdentitySyncProvider);
    ref.watch(sttLifecycleProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => c.l10n.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      localeResolutionCallback: (locale, supported) {
        if (locale == null) return const Locale('en');
        for (final s in supported) {
          if (s.languageCode == locale.languageCode) return s;
        }
        return const Locale('en');
      },
    );
  }
}
