import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/dates.dart';
import '../domain/extraction_models.dart';

/// Edits one extracted item before approval.
Future<ExtractedItem?> showItemEditor(
  BuildContext context,
  ExtractedItem item, {
  required String timezone,
}) => showModalBottomSheet<ExtractedItem>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _ItemEditor(item: item),
);

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({required this.item});
  final ExtractedItem item;

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late ExtractedItem _i = widget.item;
  late final _title = TextEditingController(text: widget.item.title);
  late final _desc = TextEditingController(text: widget.item.description ?? '');
  late final _list = TextEditingController(
    text: widget.item.listItems.join('\n'),
  );

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _list.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _i.date == null ? now : DateTime.tryParse(_i.date!) ?? now;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (d != null) {
      setState(
        () => _i = _i.copyWith(
          date: Dates.isoDate(d),
          requiresClarification: false,
        ),
      );
    }
  }

  Future<void> _pickTime() async {
    final parts = (_i.time ?? '09:00').split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
    );
    if (t != null) {
      setState(
        () => _i = _i.copyWith(
          time:
              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
          date: _i.date ?? Dates.isoDate(DateTime.now()),
          requiresClarification: false,
        ),
      );
    }
  }

  void _done() {
    Navigator.pop(
      context,
      _i.copyWith(
        title: _title.text.trim(),
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        listItems: _list.text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final timed =
        _i.type == ItemType.task ||
        _i.type == ItemType.event ||
        _i.type == ItemType.reminder;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<ItemType>(
              showSelectedIcon: false,
              segments: [
                for (final t in ItemType.values)
                  ButtonSegment(
                    value: t,
                    icon: Icon(ItemVisuals.icon(t), size: 18),
                    tooltip: l.itemType(t),
                  ),
              ],
              selected: {_i.type},
              onSelectionChanged: (s) =>
                  setState(() => _i = _i.copyWith(type: s.first)),
            ),
            const SizedBox(height: Space.sm),
            Text(
              l.itemType(_i.type),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: l.fieldTitle),
              autofocus: _i.title.isEmpty,
            ),
            const SizedBox(height: Space.md),
            if (_i.type == ItemType.shoppingList)
              TextField(
                controller: _list,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(labelText: l.fieldItems),
              )
            else
              TextField(
                controller: _desc,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(labelText: l.fieldDescription),
              ),
            if (timed) ...[
              const SizedBox(height: Space.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(
                        _i.date == null
                            ? l.noDate
                            : DateFormat.yMMMd(context.localeName)
                                  .format(DateTime.parse(_i.date!)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(_i.time ?? l.noTime),
                    ),
                  ),
                  if (_i.date != null || _i.time != null)
                    IconButton(
                      tooltip: l.clear,
                      onPressed: () => setState(
                        () => _i = _i.copyWith(date: null, time: null),
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              const SizedBox(height: Space.md),
              DropdownButtonFormField<String?>(
                initialValue: _i.recurrence,
                decoration: InputDecoration(labelText: l.fieldRecurrence),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.recurrenceNone)),
                  for (final r in kRecurrences)
                    DropdownMenuItem(value: r, child: Text(l.recurrence(r))),
                ],
                onChanged: (v) =>
                    setState(() => _i = _i.copyWith(recurrence: v)),
              ),
            ],
            const SizedBox(height: Space.md),
            DropdownButtonFormField<String?>(
              initialValue: _i.category,
              decoration: InputDecoration(labelText: l.fieldCategory),
              items: [
                const DropdownMenuItem(value: null, child: Text('—')),
                for (final c in kCategories)
                  DropdownMenuItem(value: c, child: Text(l.category(c))),
              ],
              onChanged: (v) => setState(() => _i = _i.copyWith(category: v)),
            ),
            if (_i.type == ItemType.task || _i.type == ItemType.event) ...[
              const SizedBox(height: Space.md),
              Text(
                l.fieldPriority,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: Space.sm),
              SegmentedButton<ItemPriority>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ItemPriority.none,
                    label: Text(l.priorityNone),
                  ),
                  ButtonSegment(
                    value: ItemPriority.low,
                    label: Text(l.priorityLow),
                  ),
                  ButtonSegment(
                    value: ItemPriority.medium,
                    label: Text(l.priorityMedium),
                  ),
                  ButtonSegment(
                    value: ItemPriority.high,
                    label: Text(l.priorityHigh),
                  ),
                ],
                selected: {_i.priority},
                onSelectionChanged: (s) =>
                    setState(() => _i = _i.copyWith(priority: s.first)),
              ),
            ],
            const SizedBox(height: Space.xl),
            FilledButton(onPressed: _done, child: Text(l.done)),
          ],
        ),
      ),
    );
  }
}
