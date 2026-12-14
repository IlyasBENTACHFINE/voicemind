import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ai_processing/domain/extraction_models.dart'
    show kCategories, kRecurrences;
import '../data/task_repository.dart';

/// Create (task == null) or edit a task.
Future<void> showTaskEditor(BuildContext context, {TaskRow? task}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TaskEditorSheet(task: task),
    );

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({super.key, this.task});
  final TaskRow? task;

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _desc = TextEditingController(
    text: widget.task?.description ?? '',
  );
  late DateTime? _due = widget.task?.dueAt;
  late bool _hasTime = widget.task?.hasDueTime ?? false;
  late int _priority = widget.task?.priority ?? 0;
  late String? _category = widget.task?.category;
  late String? _recurrence = widget.task?.recurrence;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final repo = ref.read(taskRepositoryProvider);
    if (widget.task == null) {
      await repo.create(
        title: title,
        description: _desc.text,
        dueAt: _due,
        hasDueTime: _hasTime,
        priority: _priority,
        category: _category,
        recurrence: _recurrence,
      );
    } else {
      await repo.update(
        widget.task!.id,
        title: title,
        description: Value(
          _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        ),
        dueAt: Value(_due),
        hasDueTime: _hasTime,
        priority: _priority,
        category: Value(_category),
        recurrence: Value(_recurrence),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (d == null) return;
    setState(
      () => _due = DateTime(
        d.year,
        d.month,
        d.day,
        _due?.hour ?? 9,
        _due?.minute ?? 0,
      ),
    );
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due ?? DateTime.now()),
    );
    if (t == null) return;
    final base = _due ?? DateTime.now();
    setState(() {
      _due = DateTime(base.year, base.month, base.day, t.hour, t.minute);
      _hasTime = true;
    });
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
              widget.task == null ? l.newTask : l.edit,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _title,
              autofocus: widget.task == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: l.fieldTitle),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: Space.sm),
            TextField(
              controller: _desc,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(hintText: l.fieldDescription),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: Text(
                      _due == null
                          ? l.noDate
                          : DateFormat.MMMEd(context.localeName).format(_due!),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(
                      _hasTime && _due != null
                          ? DateFormat.Hm(context.localeName).format(_due!)
                          : l.noTime,
                    ),
                  ),
                ),
                if (_due != null)
                  IconButton(
                    tooltip: l.clear,
                    onPressed: () => setState(() {
                      _due = null;
                      _hasTime = false;
                    }),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(l.priorityNone)),
                ButtonSegment(value: 1, label: Text(l.priorityLow)),
                ButtonSegment(value: 2, label: Text(l.priorityMedium)),
                ButtonSegment(value: 3, label: Text(l.priorityHigh)),
              ],
              selected: {_priority},
              onSelectionChanged: (s) => setState(() => _priority = s.first),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _category,
                    decoration: InputDecoration(labelText: l.fieldCategory),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('—')),
                      for (final c in kCategories)
                        DropdownMenuItem(value: c, child: Text(l.category(c))),
                    ],
                    onChanged: (v) => setState(() => _category = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _recurrence,
                    decoration: InputDecoration(labelText: l.fieldRecurrence),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.recurrenceNone),
                      ),
                      for (final r in kRecurrences)
                        DropdownMenuItem(
                          value: r,
                          child: Text(l.recurrence(r)),
                        ),
                    ],
                    onChanged: (v) => setState(() => _recurrence = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton(onPressed: _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
