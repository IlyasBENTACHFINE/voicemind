import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../ai_processing/domain/extraction_models.dart' show kRecurrences;
import '../data/reminder_repository.dart';

final _remindersProvider = StreamProvider.autoDispose<List<ReminderRow>>(
  (ref) => ref.watch(reminderRepositoryProvider).watch(includeCompleted: true),
);
final _notifEnabledProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(notificationServiceProvider).areEnabled(),
);

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final list = ref.watch(_remindersProvider);
    final enabled = ref.watch(_notifEnabledProvider).value ?? true;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.remindersTitle),
        actions: [
          IconButton(
            tooltip: l.newReminder,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _edit(context, ref),
          ),
        ],
      ),
      body: ConstrainedContent(
        child: Column(
          children: [
            if (!enabled)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: Radii.card,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_off_outlined,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.notificationsDisabled,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                        await ref
                            .read(reminderRepositoryProvider)
                            .rescheduleAll();
                        ref.invalidate(_notifEnabledProvider);
                      },
                      child: Text(l.enableNotifications),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: list.when(
                loading: () => const SkeletonList(),
                error: (_, _) => const ErrorState(),
                data: (rows) => rows.isEmpty
                    ? EmptyState(
                        icon: Icons.notifications_none_rounded,
                        message: l.emptyReminders,
                        action: l.newReminder,
                        onAction: () => _edit(context, ref),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: rows.length,
                        itemBuilder: (_, i) => _ReminderTile(
                          r: rows[i],
                          onEdit: () => _edit(context, ref, rows[i]),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    ReminderRow? r,
  ]) async {
    // Ask for notification permission the first time a reminder is created.
    if (r == null) {
      await ref.read(notificationServiceProvider).requestPermission();
    }
    ref.invalidate(_notifEnabledProvider);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReminderEditor(reminder: r),
    );
  }
}

class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({required this.r, required this.onEdit});
  final ReminderRow r;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final repo = ref.read(reminderRepositoryProvider);
    final now = ref.watch(clockProvider)();
    final at = r.remindAt;
    final overdue =
        at != null && at.isBefore(now) && !r.completed && r.recurrence == null;
    final fmt = r.hasTime
        ? DateFormat.MMMEd(context.localeName).add_Hm()
        : DateFormat.MMMEd(context.localeName);
    return Dismissible(
      key: ValueKey(r.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.danger,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 24),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => repo.softDelete(r),
      child: ListTile(
        onTap: onEdit,
        leading: Checkbox(
          value: r.completed,
          activeColor: AppColors.accent,
          onChanged: (v) => repo.setCompleted(r, v ?? false),
        ),
        title: Text(
          r.title,
          style: TextStyle(
            decoration: r.completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          children: [
            if (at != null)
              Pill(
                label: fmt.format(at),
                icon: Icons.alarm_rounded,
                color: overdue ? AppColors.danger : null,
              ),
            if (r.recurrence != null)
              Pill(
                label: l.recurrence(r.recurrence),
                icon: Icons.repeat_rounded,
              ),
          ],
        ),
        trailing: r.completed
            ? null
            : PopupMenuButton<Duration?>(
                tooltip: l.snooze,
                icon: const Icon(Icons.snooze_rounded),
                onSelected: (d) async {
                  if (d == null) {
                    final t = now.add(const Duration(days: 1));
                    await repo.snoozeUntil(
                      r,
                      DateTime(
                        t.year,
                        t.month,
                        t.day,
                        ReminderRepository.defaultHour,
                      ),
                    );
                  } else {
                    await repo.snooze(r, d);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: const Duration(minutes: 10),
                    child: Text(l.snooze10m),
                  ),
                  PopupMenuItem(
                    value: const Duration(hours: 1),
                    child: Text(l.snooze1h),
                  ),
                  PopupMenuItem(value: null, child: Text(l.snoozeTomorrow)),
                ],
              ),
      ),
    );
  }
}

class _ReminderEditor extends ConsumerStatefulWidget {
  const _ReminderEditor({this.reminder});
  final ReminderRow? reminder;

  @override
  ConsumerState<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends ConsumerState<_ReminderEditor> {
  late final _title = TextEditingController(text: widget.reminder?.title ?? '');
  late DateTime? _at =
      widget.reminder?.remindAt ?? DateTime.now().add(const Duration(hours: 1));
  late bool _hasTime = widget.reminder?.hasTime ?? true;
  late String? _recurrence = widget.reminder?.recurrence;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final base = _at ?? DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    setState(() {
      _hasTime = t != null;
      _at = DateTime(
        d.year,
        d.month,
        d.day,
        t?.hour ?? ReminderRepository.defaultHour,
        t?.minute ?? 0,
      );
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    final repo = ref.read(reminderRepositoryProvider);
    if (widget.reminder == null) {
      await repo.create(
        title: _title.text,
        remindAt: _at,
        hasTime: _hasTime,
        recurrence: _recurrence,
      );
    } else {
      await repo.update(
        widget.reminder!,
        title: _title.text,
        remindAt: _at,
        hasTime: _hasTime,
        recurrence: _recurrence,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.reminder == null ? l.newReminder : l.edit,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _title,
              autofocus: widget.reminder == null,
              decoration: InputDecoration(hintText: l.fieldTitle),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.alarm_rounded),
              title: Text(l.remindAt),
              trailing: Text(
                _at == null
                    ? l.noDate
                    : (_hasTime
                              ? DateFormat.yMMMEd(context.localeName).add_Hm()
                              : DateFormat.yMMMEd(context.localeName))
                          .format(_at!),
              ),
              onTap: _pick,
            ),
            DropdownButtonFormField<String?>(
              initialValue: _recurrence,
              decoration: InputDecoration(labelText: l.fieldRecurrence),
              items: [
                DropdownMenuItem(value: null, child: Text(l.recurrenceNone)),
                for (final r in kRecurrences)
                  DropdownMenuItem(value: r, child: Text(l.recurrence(r))),
              ],
              onChanged: (v) => setState(() => _recurrence = v),
            ),
            const SizedBox(height: Space.xl),
            FilledButton(onPressed: _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
