import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../../subscriptions/data/entitlement_repository.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isPro = ref.watch(entitlementsProvider).value?.isPro ?? false;
    final items = [
      (
        Icons.notifications_none_rounded,
        AppColors.reminder,
        l.remindersTitle,
        Routes.reminders,
      ),
      (
        Icons.shopping_bag_outlined,
        AppColors.shopping,
        l.shoppingTitle,
        Routes.shopping,
      ),
      (
        Icons.graphic_eq_rounded,
        AppColors.primary,
        l.historyTitle,
        Routes.history,
      ),
      (Icons.search_rounded, AppColors.event, l.search, Routes.search),
      (Icons.insights_rounded, AppColors.secondary, l.statsTitle, Routes.stats),
      (
        Icons.settings_outlined,
        Theme.of(context).colorScheme.onSurfaceVariant,
        l.settingsTitle,
        Routes.settings,
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l.moreTitle),
        actions: const [DemoBadge(), SizedBox(width: 12)],
      ),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (!isPro)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.primary,
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                  child: ListTile(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                    leading: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                    ),
                    title: Text(
                      l.premium,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      l.paywallSubtitle,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                    ),
                    onTap: () => context.push(Routes.paywall),
                  ),
                ),
              ),
            Card(
              child: Column(
                children: [
                  for (final (i, it) in items.indexed) ...[
                    if (i > 0) const Divider(indent: 56),
                    ListTile(
                      leading: Icon(it.$1, color: it.$2),
                      title: Text(it.$3),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(it.$4),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
