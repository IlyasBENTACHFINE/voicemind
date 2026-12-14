import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../data/note_repository.dart';

class _NotesFilter extends Notifier<(NoteFilter, String)> {
  @override
  (NoteFilter, String) build() => (NoteFilter.all, '');
  void set(NoteFilter f) => state = (f, state.$2);
  void query(String q) => state = (state.$1, q);
}

final _notesFilterProvider =
    NotifierProvider<_NotesFilter, (NoteFilter, String)>(_NotesFilter.new);

final _notesProvider = StreamProvider.autoDispose<List<NoteRow>>((ref) {
  final f = ref.watch(_notesFilterProvider);
  return ref.watch(noteRepositoryProvider).watch(filter: f.$1, query: f.$2);
});

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = ref.watch(_notesFilterProvider);
    final notes = ref.watch(_notesProvider);
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notesTitle),
        actions: [
          IconButton(
            tooltip: l.newNote,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push(Routes.note('new')),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: l.search,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: ref.read(_notesFilterProvider.notifier).query,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final (filter, label) in [
                  (NoteFilter.all, l.filterAll),
                  (NoteFilter.favorites, l.favorites),
                  (NoteFilter.ideas, l.typeIdea),
                  (NoteFilter.archived, l.archived),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: f.$1 == filter,
                      onSelected: (_) =>
                          ref.read(_notesFilterProvider.notifier).set(filter),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: notes.when(
              loading: () => const SkeletonList(),
              error: (_, _) =>
                  ErrorState(onRetry: () => ref.invalidate(_notesProvider)),
              data: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.notes_rounded,
                      message: l.emptyNotes,
                      action: l.newNote,
                      onAction: () => context.push(Routes.note('new')),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: wide ? 3 : 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: list.length,
                      itemBuilder: (_, i) => _NoteCard(note: list[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});
  final NoteRow note;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tags = NoteRepository.splitTags(note.tags);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.note(note.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (note.isIdea)
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 16,
                      color: AppColors.idea,
                    ),
                  if (note.isIdea) const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      note.title.isEmpty ? context.l10n.untitled : note.title,
                      style: t.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (note.favorite)
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                ],
              ),
              const SizedBox(height: Space.sm),
              Expanded(
                child: Text(
                  note.body,
                  style: t.bodySmall,
                  overflow: TextOverflow.fade,
                ),
              ),
              if (tags.isNotEmpty)
                Text(
                  tags.map((t) => '#$t').join(' '),
                  style: t.labelSmall?.copyWith(color: AppColors.primary),
                  maxLines: 1,
                ),
              Text(
                DateFormat.MMMd(context.localeName).format(note.updatedAt),
                style: t.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
