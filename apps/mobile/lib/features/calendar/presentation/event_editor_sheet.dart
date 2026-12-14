import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../ai_processing/domain/extraction_models.dart' show kRecurrences;
import '../data/event_repository.dart';

Future<void> showEventEditor(
  BuildContext context, {
  EventRow? event,
  DateTime? day,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _EventEditor(event: event, day: day),
);

class _EventEditor extends ConsumerStatefulWidget {
  const _EventEditor({this.event, this.day});
  final EventRow? event;
  final DateTime? day;

  @override
  ConsumerState<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends ConsumerState<_EventEditor> {
  late final _title = TextEditingController(text: widget.event?.title ?? '');
  late final _location = TextEditingController(
    text: widget.event?.location ?? '',
  );
  late final _desc = TextEditingController(
    text: widget.event?.description ?? '',
  );
  late DateTime _start =
      widget.event?.startAt ??
      () {
        final d = widget.day ?? DateTime.now();
        final now = DateTime.now();
        return DateTime(d.year, d.month, d.day, now.hour + 1);
      }();
  late DateTime? _end =
      widget.event?.endAt ?? _start.add(const Duration(hours: 1));
  late bool _allDay = widget.event?.allDay ?? false;
  late String? _recurrence = widget.event?.recurrence;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final base = start ? _start : (_end ?? _start);
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    var t = TimeOfDay.fromDateTime(base);
    if (!_allDay) {
      final picked = await showTimePicker(context: context, initialTime: t);
      if (picked != null) t = picked;
    }
    final value = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    setState(() {
      if (start) {
        final dur = _end?.difference(_start) ?? const Duration(hours: 1);
        _start = value;
        _end = value.add(dur);
      } else {
        _end = value.isBefore(_start)
            ? _start.add(const Duration(hours: 1))
            : value;
      }
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    final repo = ref.read(eventRepositoryProvider);
    String? n(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final start = _allDay
        ? DateTime(_start.year, _start.month, _start.day)
        : _start;
    if (widget.event == null) {
      await repo.create(
        title: _title.text,
        startAt: start,
        endAt: _allDay ? null : _end,
        allDay: _allDay,
        location: n(_location),
        description: n(_desc),
        recurrence: _recurrence,
      );
    } else {
      await repo.update(
        widget.event!.id,
        title: _title.text,
        startAt: start,
        endAt: _allDay ? null : _end,
        allDay: _allDay,
        location: n(_location),
        description: n(_desc),
        recurrence: _recurrence,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fmt = _allDay
        ? DateFormat.yMMMEd(context.localeName)
        : DateFormat.yMMMEd(context.localeName).add_Hm();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.event == null ? l.newEvent : l.edit,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.event != null)
                  IconButton(
                    tooltip: l.delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: l.delete,
                        destructive: true,
                        confirmLabel: l.delete,
                      );
                      if (!ok) return;
                      await ref
                          .read(eventRepositoryProvider)
                          .softDelete(widget.event!.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _title,
              autofocus: widget.event == null,
              decoration: InputDecoration(hintText: l.fieldTitle),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.allDay),
              value: _allDay,
              onChanged: (v) => setState(() => _allDay = v),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_arrow_rounded),
              title: Text(l.startTime),
              trailing: Text(fmt.format(_start)),
              onTap: () => _pick(true),
            ),
            if (!_allDay)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.stop_rounded),
                title: Text(l.endTime),
                trailing: Text(_end == null ? '—' : fmt.format(_end!)),
                onTap: () => _pick(false),
              ),
            const SizedBox(height: Space.sm),
            TextField(
              controller: _location,
              decoration: InputDecoration(
                hintText: l.fieldLocation,
                prefixIcon: const Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: Space.sm),
            TextField(
              controller: _desc,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(hintText: l.fieldDescription),
            ),
            const SizedBox(height: Space.sm),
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
