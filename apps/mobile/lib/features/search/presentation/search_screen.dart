import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/common.dart';
import '../../ai_processing/domain/extraction_models.dart';
import '../data/search_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  Timer? _debounce;
  List<SearchHit>? _hits;
  String _q = '';

  void _onChanged(String q) {
    _q = q;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () async {
      final hits = await ref.read(searchRepositoryProvider).search(q);
      if (mounted && q == _q) setState(() => _hits = hits);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  (IconData, Color, String) _visual(SearchKind k, AppLocalizations l) =>
      switch (k) {
        SearchKind.task => (
          ItemVisuals.icon(ItemType.task),
          ItemVisuals.color(ItemType.task),
          l.typeTask,
        ),
        SearchKind.note => (
          ItemVisuals.icon(ItemType.note),
          ItemVisuals.color(ItemType.note),
          l.typeNote,
        ),
        SearchKind.event => (
          ItemVisuals.icon(ItemType.event),
          ItemVisuals.color(ItemType.event),
          l.typeEvent,
        ),
        SearchKind.reminder => (
          ItemVisuals.icon(ItemType.reminder),
          ItemVisuals.color(ItemType.reminder),
          l.typeReminder,
        ),
        SearchKind.shopping => (
          ItemVisuals.icon(ItemType.shoppingList),
          ItemVisuals.color(ItemType.shoppingList),
          l.typeShopping,
        ),
        SearchKind.capture => (
          Icons.graphic_eq_rounded,
          Theme.of(context).colorScheme.primary,
          l.transcription,
        ),
      };

  void _open(SearchHit h) => switch (h.kind) {
    SearchKind.task => context.push(Routes.task(h.id)),
    SearchKind.note => context.push(Routes.note(h.id)),
    SearchKind.event => context.go(Routes.calendar),
    SearchKind.reminder => context.push(Routes.reminders),
    SearchKind.shopping => context.push(Routes.shoppingList(h.id)),
    SearchKind.capture => context.push(Routes.capture(h.id)),
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: l.searchHint,
            filled: false,
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
        ),
      ),
      body: ConstrainedContent(
        child: _hits == null
            ? EmptyState(icon: Icons.search_rounded, message: l.searchEmpty)
            : _hits!.isEmpty
            ? EmptyState(icon: Icons.search_off_rounded, message: l.noResults)
            : ListView.builder(
                itemCount: _hits!.length,
                itemBuilder: (_, i) {
                  final h = _hits![i];
                  final v = _visual(h.kind, l);
                  return ListTile(
                    leading: Icon(v.$1, color: v.$2),
                    title: Text(
                      h.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      [
                        v.$3,
                        ?h.subtitle,
                        if (h.date != null)
                          DateFormat.MMMd(context.localeName).format(h.date!),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _open(h),
                  );
                },
              ),
      ),
    );
  }
}
