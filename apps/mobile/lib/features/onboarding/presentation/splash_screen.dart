import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/security/log_redactor.dart';
import '../../../core/services/settings_controller.dart';
import '../../../shared/widgets/voice_widgets.dart';
import '../../authentication/data/auth_repository.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../subscriptions/data/billing_service.dart';

/// Startup: re-registers local reminders, configures billing with the
/// signed-in user, then routes based on onboarding/auth state.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 700));
    try {
      final user = ref.read(authRepositoryProvider).currentUser;
      await ref.read(billingServiceProvider).init(user?.id);
      await ref.read(reminderRepositoryProvider).rescheduleAll();
    } catch (e) {
      LogRedactor.log('startup task failed: $e');
    }
    await minDelay;
    if (!mounted) return;
    final s = ref.read(settingsProvider);
    final user = ref.read(authRepositoryProvider).currentUser;
    if (!s.onboardingDone) {
      context.go(Routes.onboarding);
    } else if (!s.authChoiceMade && user == null) {
      context.go(Routes.auth);
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VoiceMindLogo(size: 88),
            const SizedBox(height: 20),
            Text(context.l10n.appName, style: t.headlineMedium),
            const SizedBox(height: 6),
            Text(
              context.l10n.tagline,
              style: t.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
