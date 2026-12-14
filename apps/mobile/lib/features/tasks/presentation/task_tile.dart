import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../shared/widgets/common.dart';
import '../data/task_repository.dart';

class TaskTile extends ConsumerWidget {
  const TaskTile({super.key, required this.task, this.dense = false});
  final TaskRow task;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final repo = ref.read(taskRepositoryProvider);
    final now = ref.watch(clockProvider)();
    final due = task.dueAt;
    final overdue =
        due != null &&
        !task.completed &&
        (task.hasDueTime
            ? due.isBefore(now)
            : Dates.startOfDay(due).isBefore(Dates.startOfDay(now)));
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    String? dueLabel;
    if (due != null) {
      dueLabel = Dates.relativeDay(
        due,
        now,
        context.localeName,
        today: l.today,
        tomorrow: l.tomorrow,
        yesterday: l.yesterday,
      );
      if (task.hasDueTime) {
        dueLabel =
            '$dueLabel · ${DateFormat.Hm(context.localeName).format(due)}';
      }
    }

    return Dismissible(
      key: ValueKey('task-${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.danger,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 24),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await repo.softDelete(task.id);
        if (context.mounted) {
          showSnack(
            context,
            l.deleted,
            action: l.undo,
            onAction: () => repo.restore(task.id),
          );
        }
      },
      child: ListTile(
        dense: dense,
        onTap: () => context.push(Routes.task(task.id)),
        leading: Semantics(
          label: task.completed ? l.reopen : l.complete,
          child: Checkbox(
            value: task.completed,
            activeColor: AppColors.accent,
            onChanged: (v) async {
              Haptics.light();
              if (v == true) {
                await repo.complete(task.id);
              } else {
                await repo.reopen(task.id);
              }
            },
          ),
        ),
        title: Text(
          task.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t.bodyLarge?.copyWith(
            decoration: task.completed ? TextDecoration.lineThrough : null,
            color: task.completed ? muted : null,
          ),
        ),
        subtitle:
            (dueLabel == null &&
                task.recurrence == null &&
                task.category == null)
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (dueLabel != null)
                      Pill(
                        label: dueLabel,
                        icon: Icons.schedule_rounded,
                        color: overdue ? AppColors.danger : null,
                      ),
                    if (task.recurrence != null)
                      Pill(
                        label: l.recurrence(task.recurrence),
                        icon: Icons.repeat_rounded,
                      ),
                    if (task.category != null)
                      Pill(label: l.category(task.category)),
                  ],
                ),
              ),
        trailing: PriorityFlag(task.priority),
      ),
    );
  }
}
