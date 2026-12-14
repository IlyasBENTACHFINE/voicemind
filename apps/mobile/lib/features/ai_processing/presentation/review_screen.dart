import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../recording/data/capture_repository.dart';
import '../data/item_commit_service.dart';
import '../domain/extraction_models.dart';
import 'item_editor_sheet.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.captureId});
  final String captureId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  CaptureRow? _capture;
  List<ExtractedItem> _items = [];
  final Set<int> _selected = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await ref.read(captureRepositoryProvider).byId(widget.captureId);
    var items = <ExtractedItem>[];
    if (c?.extractionJson != null) {
      try {
        items = ExtractionResult.fromJson(
          jsonDecode(c!.extractionJson!) as Map<String, dynamic>,
        ).items;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _capture = c;
      _items = items;
      _selected
        ..clear()
        ..addAll(List.generate(items.length, (i) => i));
      _loading = false;
    });
  }

  Future<void> _save({required bool all}) async {
    final l = context.l10n;
    final chosen = [
      for (var i = 0; i < _items.length; i++)
        if (all || _selected.contains(i)) _items[i],
    ];
    if (chosen.isEmpty) return;
    // Never invent a date: an event the speaker didn't date must be completed
    // by the user before it can be saved.
    final undated = _items.indexWhere(
      (i) => chosen.contains(i) && i.type == ItemType.event && i.date == null,
    );
    if (undated != -1) {
      showSnack(context, l.eventNeedsDate);
      await _edit(undated);
      return;
    }
    setState(() => _saving = true);
    final n = await ref
        .read(itemCommitServiceProvider)
        .commit(widget.captureId, chosen);
    unawaited(
      ref.read(analyticsProvider).log(AnalyticsEvent.itemsApproved, {
        'count': n,
      }),
    );
    Haptics.success();
    if (!mounted) return;
    showSnack(context, l.reviewSaved(n));
    context.go(Routes.home);
  }

  Future<void> _correctTranscript() async {
    final l = context.l10n;
    final c = TextEditingController(text: _capture?.transcript ?? '');
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.reviewCorrect, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: Space.md),
            TextField(
              controller: c,
              minLines: 4,
              maxLines: 10,
              autofocus: true,
            ),
            const SizedBox(height: Space.md),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, c.text),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l.reviewReprocess),
            ),
          ],
        ),
      ),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    final repo = ref.read(captureRepositoryProvider);
    await repo.setTranscript(widget.captureId, text.trim());
    if (mounted) context.pushReplacement(Routes.process(widget.captureId));
  }

  Future<void> _edit(int index) async {
    final updated = await showItemEditor(
      context,
      _items[index],
      timezone: ref.read(timezoneNameProvider),
    );
    if (updated != null) setState(() => _items[index] = updated);
  }

  Future<void> _addManual() async {
    final item = await showItemEditor(
      context,
      ExtractedItem(
        type: ItemType.task,
        title: '',
        timezone: ref.read(timezoneNameProvider),
      ),
      timezone: ref.read(timezoneNameProvider),
    );
    if (item != null && item.title.trim().isNotEmpty) {
      setState(() {
        _items.add(item);
        _selected.add(_items.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    if (_loading) return const Scaffold(body: SkeletonList(count: 6));
    final c = _capture;
    final groups = <ItemType, List<int>>{};
    for (var i = 0; i < _items.length; i++) {
      groups.putIfAbsent(_items[i].type, () => []).add(i);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l.reviewTitle),
        actions: [
          IconButton(
            tooltip: l.add,
            onPressed: _addManual,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 140),
          children: [
            if (c?.usedLocalParser ?? false)
              Container(
                margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: Radii.card,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.localParserNotice, style: t.bodySmall),
                    ),
                  ],
                ),
              ),
            if (c?.transcript != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.reviewTranscript.toUpperCase(),
                          style: t.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(c!.transcript!, style: t.bodyMedium),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: _correctTranscript,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(l.reviewCorrect),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_items.isEmpty)
              EmptyState(
                icon: Icons.search_off_rounded,
                message: l.reviewNoItems,
                action: l.reviewCorrect,
                onAction: _correctTranscript,
              ),
            for (final g in groups.entries) ...[
              SectionHeader(l.itemType(g.key)),
              for (final i in g.value)
                _ReviewItemCard(
                  key: ValueKey('item-$i-${_items[i].hashCode}'),
                  item: _items[i],
                  selected: _selected.contains(i),
                  onToggle: (v) => setState(
                    () => v ? _selected.add(i) : _selected.remove(i),
                  ),
                  onEdit: () => _edit(i),
                  onRemove: () => setState(() {
                    _items.removeAt(i);
                    final shifted = _selected
                        .where((s) => s != i)
                        .map((s) => s > i ? s - 1 : s)
                        .toSet();
                    _selected
                      ..clear()
                      ..addAll(shifted);
                  }),
                ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(all: true),
                        child: Text(l.reviewApproveAll),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving || _selected.isEmpty
                            ? null
                            : () => _save(all: false),
                        child: Text(l.reviewApproveSelected(_selected.length)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ReviewItemCard extends StatelessWidget {
  const _ReviewItemCard({
    super.key,
    required this.item,
    required this.selected,
    required this.onToggle,
    required this.onEdit,
    required this.onRemove,
  });

  final ExtractedItem item;
  final bool selected;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final color = ItemVisuals.color(item.type);
    final when = <String>[];
    if (item.date != null) {
      final d = DateTime.tryParse(item.date!);
      if (d != null) when.add(DateFormat.MMMEd(context.localeName).format(d));
    }
    if (item.time != null) when.add(item.time!);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Card(
        child: InkWell(
          borderRadius: Radii.card,
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: selected,
                  onChanged: (v) => onToggle(v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              ItemVisuals.icon(item.type),
                              size: 16,
                              color: color,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(item.title, style: t.titleMedium),
                            ),
                          ],
                        ),
                        if (item.listItems.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(item.listItems.join(' · '), style: t.bodyMedium),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (when.isNotEmpty)
                              Pill(
                                label: when.join(' · '),
                                icon: Icons.schedule_rounded,
                                color: color,
                              ),
                            if (item.recurrence != null)
                              Pill(
                                label: l.recurrence(item.recurrence),
                                icon: Icons.repeat_rounded,
                              ),
                            if (item.category != null)
                              Pill(label: l.category(item.category)),
                            if (item.priority != ItemPriority.none)
                              Pill(
                                label: l.priority(
                                  ItemCommitService.priorityToInt(
                                    item.priority,
                                  ),
                                ),
                                icon: Icons.flag_rounded,
                                color: ItemVisuals.priority(
                                  ItemCommitService.priorityToInt(
                                    item.priority,
                                  ),
                                ),
                              ),
                            if (item.people.isNotEmpty)
                              Pill(
                                label: item.people.join(', '),
                                icon: Icons.person_outline_rounded,
                              ),
                            if (item.requiresClarification)
                              Pill(
                                label: l.needsClarification,
                                icon: Icons.help_outline_rounded,
                                color: AppColors.warning,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.removeItem,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
