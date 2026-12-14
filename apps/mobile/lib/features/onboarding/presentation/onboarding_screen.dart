import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/haptics.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/voice_widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).completeOnboarding();
    await ref.read(analyticsProvider).log(AnalyticsEvent.onboardingCompleted);
    if (!mounted) return;
    final hasBackend = ref.read(appConfigProvider).hasBackend;
    if (!hasBackend) {
      await ref.read(settingsProvider.notifier).setAuthChoiceMade(true);
    }
    if (!mounted) return;
    context.go(hasBackend ? Routes.auth : Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pages = [
      (l.onb1Title, l.onb1Body, _IllustrationSpeak()),
      (l.onb2Title, l.onb2Body, const _IllustrationOrganize()),
      (l.onb3Title, l.onb3Body, const _IllustrationControl()),
    ];
    final last = _page == pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _finish, child: Text(l.skip)),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) {
                  Haptics.selection();
                  setState(() => _page = i);
                },
                itemBuilder: (context, i) {
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 220, child: Center(child: p.$3)),
                        const SizedBox(height: Space.xxl),
                        Text(
                          p.$1,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          p.$2,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: Motion.of(context, Motion.normal),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? AppColors.primary
                          : Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: last
                      ? _finish
                      : () => _controller.nextPage(
                          duration: Motion.of(context, Motion.slow),
                          curve: Motion.curve,
                        ),
                  child: Text(last ? l.getStarted : l.next),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IllustrationSpeak extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MicButton(
    onPressed: null,
    size: 110,
    semanticLabel: context.l10n.onb1Title,
  );
}

class _IllustrationOrganize extends StatelessWidget {
  const _IllustrationOrganize();

  @override
  Widget build(BuildContext context) {
    final rows = [
      (Icons.event_rounded, AppColors.event, 0.7),
      (Icons.check_circle_outline_rounded, AppColors.task, 0.55),
      (Icons.shopping_bag_outlined, AppColors.shopping, 0.45),
      (Icons.lightbulb_outline_rounded, AppColors.idea, 0.6),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in rows)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            width: 240,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.all(Radii.md),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Row(
              children: [
                Icon(r.$1, color: r.$2, size: 20),
                const SizedBox(width: 12),
                Container(
                  height: 8,
                  width: 170 * r.$3,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _IllustrationControl extends StatelessWidget {
  const _IllustrationControl();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 170,
        height: 170,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accent.withValues(alpha: 0.12),
        ),
      ),
      const Icon(Icons.verified_rounded, size: 84, color: AppColors.accent),
    ],
  );
}
