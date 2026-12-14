import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../data/task_repository.dart';
import 'task_editor_sheet.dart';

final _taskProvider = StreamProvider.autoDispose.family<TaskRow?, String>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchById(id),
);
final _subtasksProvider = StreamProvider.autoDispose
    .family<List<SubtaskRow>, String>(
      (ref, id) => ref.watch(taskRepositoryProvider).watchSubtasks(id),
    );

class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});
  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final _sub = TextEditingController();

  @override
  void dispose() {
    _sub.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final repo = ref.read(taskRepositoryProvider);
    final task = ref.watch(_taskProvider(widget.taskId));
    final subs = ref.watch(_subtasksProvider(widget.taskId)).value ?? const [];
    return task.when(
      loading: () => const Scaffold(body: SkeletonList()),
      error: (_, _) => const Scaffold(body: ErrorState()),
      data: (task) {
        if (task == null || task.deletedAt != null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.delete_outline_rounded,
              message: l.deleted,
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: l.edit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showTaskEditor(context, task: task),
              ),
              IconButton(
                tooltip: l.delete,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  await repo.softDelete(task.id);
                  if (context.mounted) {
                    showSnack(
                      context,
                      l.deleted,
                      action: l.undo,
                      onAction: () => repo.restore(task.id),
                    );
                    context.pop();
                  }
                },
              ),
            ],
          ),
          body: ConstrainedContent(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  task.title,
                  style: t.headlineSmall?.copyWith(
                    decoration: task.completed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (task.dueAt != null)
                      Pill(
                        icon: Icons.schedule_rounded,
                        label: task.hasDueTime
                            ? DateFormat.yMMMEd(context.localeName)
                                  .add_Hm()
                                  .format(task.dueAt!)
                            : DateFormat.yMMMEd(context.localeName)
                                  .format(task.dueAt!),
                      ),
                    if (task.priority > 0)
                      Pill(
                        icon: Icons.flag_rounded,
                        label: l.priority(task.priority),
                        color: ItemVisuals.priority(task.priority),
                      ),
                    if (task.recurrence != null)
                      Pill(
                        icon: Icons.repeat_rounded,
                        label: l.recurrence(task.recurrence),
                      ),
                    if (task.category != null)
                      Pill(label: l.category(task.category)),
                  ],
                ),
                if (task.description != null) ...[
                  const SizedBox(height: Space.lg),
                  Text(task.description!, style: t.bodyLarge),
                ],
                if (task.sourceCaptureId != null) ...[
                  const SizedBox(height: Space.md),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () =>
                          context.push(Routes.capture(task.sourceCaptureId!)),
                      icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                      label: Text(l.historyTitle),
                    ),
                  ),
                ],
                SectionHeader(l.subtasks),
                for (final s in subs)
                  CheckboxListTile(
                    value: s.completed,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.accent,
                    title: Text(
                      s.title,
                      style: TextStyle(
                        decoration: s.completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    onChanged: (_) => repo.toggleSubtask(s),
                    secondary: IconButton(
                      tooltip: l.delete,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => repo.deleteSubtask(s.id),
                    ),
                  ),
                TextField(
                  controller: _sub,
                  decoration: InputDecoration(
                    hintText: l.addSubtask,
                    prefixIcon: const Icon(Icons.add_rounded),
                  ),
                  onSubmitted: (v) async {
                    if (v.trim().isEmpty) return;
                    await repo.addSubtask(task.id, v);
                    _sub.clear();
                  },
                ),
                const SizedBox(height: Space.xxl),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: task.completed ? null : AppColors.accent,
                  ),
                  onPressed: () async {
                    Haptics.success();
                    if (task.completed) {
                      await repo.reopen(task.id);
                    } else {
                      await repo.complete(task.id);
                      if (context.mounted) showSnack(context, l.taskCompleted);
                    }
                  },
                  icon: Icon(
                    task.completed ? Icons.undo_rounded : Icons.check_rounded,
                  ),
                  label: Text(task.completed ? l.reopen : l.complete),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
