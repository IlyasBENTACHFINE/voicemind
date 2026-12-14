import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/haptics.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/dates.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/voice_widgets.dart';
import '../../calendar/data/event_repository.dart';
import '../../history/presentation/history_screen.dart';
import '../../recording/data/capture_repository.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/presentation/task_editor_sheet.dart';
import '../../tasks/presentation/task_tile.dart';

final _todayTasksProvider = StreamProvider.autoDispose<List<TaskRow>>(
  (ref) => ref.watch(taskRepositoryProvider).watchDueToday(),
);
final _overdueProvider = StreamProvider.autoDispose<List<TaskRow>>(
  (ref) => ref.watch(taskRepositoryProvider).watchOverdue(),
);
final _upcomingEventsProvider = StreamProvider.autoDispose<List<EventRow>>(
  (ref) => ref.watch(eventRepositoryProvider).watchUpcoming(limit: 4),
);
final _recentCapturesProvider = StreamProvider.autoDispose<List<CaptureRow>>(
  (ref) => ref.watch(captureRepositoryProvider).watchAll(limit: 3),
);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final now = ref.watch(clockProvider)();
    final name = ref.watch(settingsProvider.select((s) => s.displayName));
    final today = ref.watch(_todayTasksProvider);
    final overdue = ref.watch(_overdueProvider).value ?? const [];
    final events = ref.watch(_upcomingEventsProvider).value ?? const [];
    final recent = ref.watch(_recentCapturesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final greeting = now.hour < 12
        ? l.greetingMorning
        : now.hour < 18
        ? l.greetingAfternoon
        : l.greetingEvening;

    final todayList = today.value ?? const <TaskRow>[];
    final done = todayList.where((x) => x.completed).length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ConstrainedContent(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat.MMMMEEEEd(context.localeName)
                                  .format(now)
                                  .toUpperCase(),
                              style: t.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              name.isEmpty ? greeting : '$greeting, $name',
                              style: t.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                      const DemoBadge(),
                      IconButton(
                        tooltip: l.search,
                        onPressed: () => context.push(Routes.search),
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    children: [
                      MicButton(
                        semanticLabel: l.tapToSpeak,
                        size: 96,
                        onPressed: () {
                          Haptics.medium();
                          context.push(Routes.record);
                        },
                      ),
                      Text(
                        l.tapToSpeak,
                        style: t.labelLarge?.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _QuickActions()),
              if (todayList.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: _ProgressCard(done: done, total: todayList.length),
                  ),
                ),
              if (overdue.isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionHeader(l.dashboardOverdue)),
                SliverList.builder(
                  itemCount: overdue.length,
                  itemBuilder: (_, i) =>
                      TaskTile(task: overdue[i], dense: true),
                ),
              ],
              SliverToBoxAdapter(
                child: SectionHeader(
                  l.dashboardToday,
                  action: l.seeAll,
                  onAction: () => context.go(Routes.tasks),
                ),
              ),
              if (today.isLoading)
                const SliverToBoxAdapter(child: SkeletonList(count: 3))
              else if (todayList.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      l.nothingToday,
                      style: t.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: todayList.length,
                  itemBuilder: (_, i) =>
                      TaskTile(task: todayList[i], dense: true),
                ),
              if (events.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader(
                    l.dashboardUpcomingEvents,
                    action: l.seeAll,
                    onAction: () => context.go(Routes.calendar),
                  ),
                ),
                SliverList.builder(
                  itemCount: events.length,
                  itemBuilder: (_, i) =>
                      _EventRowTile(event: events[i], now: now),
                ),
              ],
              if (recent.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader(
                    l.dashboardRecent,
                    action: l.seeAll,
                    onAction: () => context.push(Routes.history),
                  ),
                ),
                SliverList.builder(
                  itemCount: recent.length,
                  itemBuilder: (_, i) => CaptureTile(capture: recent[i]),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final actions = [
      (Icons.keyboard_rounded, l.quickType, () => context.push(Routes.type)),
      (Icons.add_task_rounded, l.quickTask, () => showTaskEditor(context)),
      (
        Icons.note_add_outlined,
        l.quickNote,
        () => context.push(Routes.note('new')),
      ),
      (
        Icons.shopping_bag_outlined,
        l.quickShopping,
        () => context.push(Routes.shopping),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final a in actions)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: Radii.card,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: Radii.card,
                    onTap: a.$3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          Icon(a.$1, color: AppColors.primary),
                          const SizedBox(height: 6),
                          Text(
                            a.$2,
                            style: Theme.of(context).textTheme.labelMedium,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final v = total == 0 ? 0.0 : done / total;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: v),
                duration: Motion.of(context, Motion.slow),
                builder: (_, value, _) => CircularProgressIndicator(
                  value: value,
                  strokeWidth: 5,
                  color: AppColors.accent,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainer,
                  strokeCap: StrokeCap.round,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                context.l10n.dashboardProgress(done, total),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventRowTile extends StatelessWidget {
  const _EventRowTile({required this.event, required this.now});
  final EventRow event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final day = Dates.relativeDay(
      event.startAt,
      now,
      context.localeName,
      today: l.today,
      tomorrow: l.tomorrow,
      yesterday: l.yesterday,
    );
    final time = event.allDay
        ? l.allDay
        : DateFormat.Hm(context.localeName).format(event.startAt);
    return ListTile(
      dense: true,
      leading: Container(
        width: 4,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.event,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      title: Text(event.title, style: Theme.of(context).textTheme.bodyLarge),
      subtitle: Text(
        '$day · $time${event.location == null ? '' : ' · ${event.location}'}',
      ),
      onTap: () => context.go(Routes.calendar),
    );
  }
}
