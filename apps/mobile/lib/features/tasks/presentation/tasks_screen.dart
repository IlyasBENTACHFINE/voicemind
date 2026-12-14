import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../data/task_repository.dart';
import '../domain/task_query.dart';
import 'task_editor_sheet.dart';
import 'task_tile.dart';

class TaskQueryController extends Notifier<TaskQuery> {
  @override
  TaskQuery build() => const TaskQuery();
  void set(TaskQuery q) => state = q;
}

final taskQueryProvider = NotifierProvider<TaskQueryController, TaskQuery>(
  TaskQueryController.new,
);

final taskListProvider = StreamProvider.autoDispose<List<TaskRow>>(
  (ref) =>
      ref.watch(taskRepositoryProvider).watch(ref.watch(taskQueryProvider)),
);

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final q = ref.watch(taskQueryProvider);
    final ctrl = ref.read(taskQueryProvider.notifier);
    final tasks = ref.watch(taskListProvider);
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l.search,
                  filled: false,
                  border: InputBorder.none,
                ),
                onChanged: (v) => ctrl.set(q.copyWith(query: v)),
              )
            : Text(l.tasksTitle),
        actions: [
          IconButton(
            tooltip: l.search,
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _search.clear();
                ctrl.set(q.copyWith(query: ''));
              }
            }),
          ),
          PopupMenuButton<TaskSort>(
            tooltip: l.sortBy,
            icon: const Icon(Icons.sort_rounded),
            initialValue: q.sort,
            onSelected: (s) => ctrl.set(q.copyWith(sort: s)),
            itemBuilder: (_) => [
              PopupMenuItem(value: TaskSort.due, child: Text(l.sortDue)),
              PopupMenuItem(
                value: TaskSort.priority,
                child: Text(l.sortPriority),
              ),
              PopupMenuItem(
                value: TaskSort.created,
                child: Text(l.sortCreated),
              ),
            ],
          ),
          IconButton(
            tooltip: l.newTask,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showTaskEditor(context),
          ),
        ],
      ),
      body: ConstrainedContent(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final f in TaskFilter.values)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(switch (f) {
                          TaskFilter.all => l.filterAll,
                          TaskFilter.open => l.filterOpen,
                          TaskFilter.today => l.filterToday,
                          TaskFilter.completed => l.filterCompleted,
                        }),
                        selected: q.filter == f,
                        onSelected: (_) => ctrl.set(q.copyWith(filter: f)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.xs),
            Expanded(
              child: tasks.when(
                loading: () => const SkeletonList(),
                error: (e, _) =>
                    ErrorState(onRetry: () => ref.invalidate(taskListProvider)),
                data: (list) => list.isEmpty
                    ? EmptyState(
                        icon: Icons.check_circle_outline_rounded,
                        message: l.emptyTasks,
                        action: l.newTask,
                        onAction: () => showTaskEditor(context),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: list.length,
                        itemBuilder: (_, i) => TaskTile(task: list[i]),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
