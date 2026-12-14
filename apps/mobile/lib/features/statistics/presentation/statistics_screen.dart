import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/dates.dart';
import '../../../shared/widgets/common.dart';
import '../../subscriptions/data/entitlement_repository.dart';
import '../data/stats_repository.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final stats = ref.watch(statsProvider);
    final ent = ref.watch(entitlementsProvider).value;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: Text(l.statsTitle)),
      body: ConstrainedContent(
        child: stats.when(
          loading: () => const SkeletonList(),
          error: (_, _) =>
              ErrorState(onRetry: () => ref.invalidate(statsProvider)),
          data: (s) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: l.statsCompleted,
                      value: '${s.completedTotal}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatTile(
                      label: l.statsCaptures,
                      value: '${s.capturesTotal}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatTile(
                      label: l.statsCompletionRate,
                      value: '${(s.completionRate * 100).round()}%',
                    ),
                  ),
                ],
              ),
              if (ent != null) ...[
                SectionHeader(l.statsUsage),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.usageOf(
                            ent.recordingsUsed,
                            ent.limits.monthlyRecordings,
                          ),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: ent.limits.monthlyRecordings == 0
                                ? 0
                                : ent.recordingsUsed /
                                      ent.limits.monthlyRecordings,
                            color: AppColors.primary,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainer,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          ent.isPro ? l.planPro : l.planFree,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              SectionHeader('${l.statsCompleted} · ${l.statsWeekly}'),
              _BarChart(
                values: s.completedPerDay,
                now: now,
                color: AppColors.accent,
                label: l.statsCompleted,
              ),
              if (ent?.limits.advancedStats ?? false) ...[
                SectionHeader('${l.statsCaptures} · ${l.statsWeekly}'),
                _BarChart(
                  values: s.capturesPerDay,
                  now: now,
                  color: AppColors.primary,
                  label: l.statsCaptures,
                ),
              ] else ...[
                const SizedBox(height: Space.lg),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.insights_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(l.featStats),
                    trailing: const Icon(Icons.lock_outline_rounded),
                    onTap: () => context.push(Routes.paywall),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 2,
          ),
        ],
      ),
    ),
  );
}

/// Accessible 7-day bar chart. Each bar exposes its value to screen readers.
class _BarChart extends StatelessWidget {
  const _BarChart({
    required this.values,
    required this.now,
    required this.color,
    required this.label,
  });
  final List<int> values;
  final DateTime now;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final max = values.fold<int>(1, (a, b) => b > a ? b : a);
    final start = Dates.startOfDay(now).subtract(const Duration(days: 6));
    final loc = context.localeName;
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Semantics(
                label:
                    '$label ${DateFormat.EEEE(loc).format(start.add(Duration(days: i)))}: ${values[i]}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${values[i]}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: values[i] / max),
                      duration: Duration(
                        milliseconds:
                            (MediaQuery.maybeDisableAnimationsOf(context) ??
                                false)
                            ? 0
                            : 500,
                      ),
                      builder: (_, v, _) => Container(
                        height: 4 + 100 * v,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: i == values.length - 1 ? 1 : 0.55,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat.E(loc).format(start.add(Duration(days: i))),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
