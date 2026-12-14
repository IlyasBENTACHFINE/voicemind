import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/services/export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/dates.dart';
import '../../../shared/widgets/common.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/domain/task_query.dart';
import '../data/event_repository.dart';
import 'event_editor_sheet.dart';

enum CalView { day, week, month }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalView _view = CalView.month;
  late DateTime _selected = Dates.startOfDay(ref.read(clockProvider)());
  late DateTime _anchor = _selected;

  (DateTime, DateTime) get _range => switch (_view) {
    CalView.day => (_selected, _selected.add(const Duration(days: 1))),
    CalView.week => (
      Dates.startOfWeek(_anchor),
      Dates.startOfWeek(_anchor).add(const Duration(days: 7)),
    ),
    CalView.month => (
      Dates.startOfWeek(Dates.startOfMonth(_anchor)),
      Dates.startOfWeek(Dates.startOfMonth(_anchor))
          .add(const Duration(days: 42)),
    ),
  };

  void _shift(int dir) => setState(() {
    switch (_view) {
      case CalView.day:
        _selected = DateTime(
          _selected.year,
          _selected.month,
          _selected.day + dir,
        );
        _anchor = _selected;
      case CalView.week:
        _anchor = DateTime(_anchor.year, _anchor.month, _anchor.day + 7 * dir);
        _selected = Dates.startOfWeek(_anchor);
      case CalView.month:
        _anchor = DateTime(_anchor.year, _anchor.month + dir, 1);
        _selected = _anchor;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (start, end) = _range;
    final events =
        ref.watch(_eventsProvider((start, end))).value ?? const <EventRow>[];
    final tasks = ref.watch(_datedTasksProvider).value ?? const <TaskRow>[];
    final dayEvents = events
        .where((e) => Dates.sameDay(e.startAt, _selected))
        .toList();
    final dayTasks = tasks
        .where((t) => t.dueAt != null && Dates.sameDay(t.dueAt!, _selected))
        .toList();
    final loc = context.localeName;
    final title = switch (_view) {
      CalView.day => DateFormat.yMMMMEEEEd(loc).format(_selected),
      CalView.week =>
        '${DateFormat.MMMd(loc).format(start)} – ${DateFormat.MMMd(loc).format(end.subtract(const Duration(days: 1)))}',
      CalView.month => DateFormat.yMMMM(loc).format(_anchor),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l.calendarTitle),
        actions: [
          IconButton(
            tooltip: l.exportIcs,
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () async {
              final svc = ref.read(exportServiceProvider);
              await svc.share(await svc.exportIcs());
            },
          ),
          IconButton(
            tooltip: l.newEvent,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showEventEditor(context, day: _selected),
          ),
        ],
      ),
      body: ConstrainedContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<CalView>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: CalView.day, label: Text(l.viewDay)),
                  ButtonSegment(value: CalView.week, label: Text(l.viewWeek)),
                  ButtonSegment(value: CalView.month, label: Text(l.viewMonth)),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() {
                  _view = s.first;
                  _anchor = _selected;
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                    tooltip: '‹',
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                    tooltip: '›',
                  ),
                ],
              ),
            ),
            if (_view == CalView.month)
              _MonthGrid(
                anchor: _anchor,
                selected: _selected,
                events: events,
                tasks: tasks,
                onSelect: (d) => setState(() => _selected = d),
              ),
            if (_view == CalView.week)
              _WeekStrip(
                start: start,
                selected: _selected,
                events: events,
                onSelect: (d) => setState(() => _selected = d),
              ),
            const Divider(height: 16),
            Expanded(
              child: dayEvents.isEmpty && dayTasks.isEmpty
                  ? EmptyState(
                      icon: Icons.event_available_rounded,
                      message: l.emptyEvents,
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        for (final e in dayEvents) _EventTile(event: e),
                        for (final t in dayTasks)
                          ListTile(
                            leading: Icon(
                              t.completed
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: AppColors.task,
                            ),
                            title: Text(t.title),
                            subtitle: t.hasDueTime
                                ? Text(DateFormat.Hm(loc).format(t.dueAt!))
                                : null,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

final _eventsProvider = StreamProvider.autoDispose
    .family<List<EventRow>, (DateTime, DateTime)>(
      (ref, r) => ref.watch(eventRepositoryProvider).watchRange(r.$1, r.$2),
    );
final _datedTasksProvider = StreamProvider.autoDispose<List<TaskRow>>(
  (ref) => ref
      .watch(taskRepositoryProvider)
      .watch(const TaskQuery(filter: TaskFilter.all))
      .map((l) => l.where((t) => t.dueAt != null).toList()),
);

class _EventTile extends ConsumerWidget {
  const _EventTile({required this.event});
  final EventRow event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final loc = context.localeName;
    final time = event.allDay
        ? l.allDay
        : '${DateFormat.Hm(loc).format(event.startAt)}${event.endAt == null ? '' : ' – ${DateFormat.Hm(loc).format(event.endAt!)}'}';
    return ListTile(
      leading: Container(
        width: 4,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.event,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      title: Text(event.title),
      subtitle: Text(
        [
          time,
          ?event.location,
          if (event.recurrence != null) l.recurrence(event.recurrence),
        ].join(' · '),
      ),
      onTap: () async {
        final original = await ref.read(eventRepositoryProvider).byId(event.id);
        if (original != null && context.mounted) {
          showEventEditor(context, event: original);
        }
      },
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.anchor,
    required this.selected,
    required this.events,
    required this.tasks,
    required this.onSelect,
  });
  final DateTime anchor;
  final DateTime selected;
  final List<EventRow> events;
  final List<TaskRow> tasks;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final start = Dates.startOfWeek(Dates.startOfMonth(anchor));
    final today = DateTime.now();
    final loc = context.localeName;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      DateFormat.E(loc).format(start.add(Duration(days: i))),
                      style: t.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var w = 0; w < 6; w++)
            Row(
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = DateTime(
                          start.year,
                          start.month,
                          start.day + w * 7 + d,
                        );
                        final inMonth = day.month == anchor.month;
                        final isSel = Dates.sameDay(day, selected);
                        final isToday = Dates.sameDay(day, today);
                        final hasEvent = events.any(
                          (e) => Dates.sameDay(e.startAt, day),
                        );
                        final hasTask = tasks.any(
                          (x) => Dates.sameDay(x.dueAt!, day) && !x.completed,
                        );
                        return Semantics(
                          button: true,
                          selected: isSel,
                          label: DateFormat.yMMMMd(loc).format(day),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => onSelect(day),
                            child: SizedBox(
                              height: 42,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSel ? AppColors.primary : null,
                                      border: isToday && !isSel
                                          ? Border.all(color: AppColors.primary)
                                          : null,
                                    ),
                                    child: Text(
                                      '${day.day}',
                                      style: t.bodyMedium?.copyWith(
                                        color: isSel
                                            ? Colors.white
                                            : inMonth
                                            ? null
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                                  .withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (hasEvent) const _Dot(AppColors.event),
                                      if (hasTask) const _Dot(AppColors.task),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: 4,
    margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.start,
    required this.selected,
    required this.events,
    required this.onSelect,
  });
  final DateTime start;
  final DateTime selected;
  final List<EventRow> events;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final loc = context.localeName;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(
                builder: (context) {
                  final day = DateTime(start.year, start.month, start.day + i);
                  final sel = Dates.sameDay(day, selected);
                  final count = events
                      .where((e) => Dates.sameDay(e.startAt, day))
                      .length;
                  return Padding(
                    padding: const EdgeInsets.all(2),
                    child: Material(
                      color: sel
                          ? AppColors.primary
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: Radii.card,
                      child: InkWell(
                        borderRadius: Radii.card,
                        onTap: () => onSelect(day),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            children: [
                              Text(
                                DateFormat.E(loc).format(day),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: sel ? Colors.white70 : null,
                                ),
                              ),
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Colors.white : null,
                                ),
                              ),
                              Text(
                                count == 0 ? ' ' : '•' * count.clamp(0, 3),
                                style: TextStyle(
                                  color: sel ? Colors.white : AppColors.event,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
