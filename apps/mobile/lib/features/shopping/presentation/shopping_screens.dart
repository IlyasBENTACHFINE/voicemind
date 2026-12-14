import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../data/shopping_repository.dart';

final _listsProvider = StreamProvider.autoDispose<List<ShoppingListSummary>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchLists(),
);
final _listProvider = StreamProvider.autoDispose
    .family<ShoppingListRow?, String>(
      (ref, id) => ref.watch(shoppingRepositoryProvider).watchList(id),
    );
final _itemsProvider = StreamProvider.autoDispose
    .family<List<ShoppingItemRow>, String>(
      (ref, id) => ref.watch(shoppingRepositoryProvider).watchItems(id),
    );

Future<String?> _askName(BuildContext context, {String initial = ''}) {
  final l = context.l10n;
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.listName),
      content: TextField(
        controller: c,
        autofocus: true,
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: Text(l.save),
        ),
      ],
    ),
  );
}

class ShoppingListsScreen extends ConsumerWidget {
  const ShoppingListsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context);
    if (name == null || name.trim().isEmpty) return;
    final id = await ref.read(shoppingRepositoryProvider).createList(name);
    if (context.mounted) context.push(Routes.shoppingList(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lists = ref.watch(_listsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.shoppingTitle),
        actions: [
          IconButton(
            tooltip: l.newList,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _create(context, ref),
          ),
        ],
      ),
      body: ConstrainedContent(
        child: lists.when(
          loading: () => const SkeletonList(),
          error: (_, _) => const ErrorState(),
          data: (rows) => rows.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  message: l.emptyShopping,
                  action: l.newList,
                  onAction: () => _create(context, ref),
                )
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final s = rows[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.shopping.withValues(
                          alpha: 0.15,
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: AppColors.shopping,
                        ),
                      ),
                      title: Text(s.list.name),
                      subtitle: Text(l.itemsLeft(s.remaining)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(Routes.shoppingList(s.list.id)),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key, required this.listId});
  final String listId;

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final _add = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _add.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _add.text;
    if (text.trim().isEmpty) return;
    // Allow "milk, eggs, bread" in one go.
    for (final part in text.split(',')) {
      await ref.read(shoppingRepositoryProvider).addItem(widget.listId, part);
    }
    _add.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final repo = ref.read(shoppingRepositoryProvider);
    final list = ref.watch(_listProvider(widget.listId)).value;
    final items = ref.watch(_itemsProvider(widget.listId)).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(list?.name ?? ''),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'rename') {
                final n = await _askName(context, initial: list?.name ?? '');
                if (n != null && n.trim().isNotEmpty) {
                  await repo.renameList(widget.listId, n);
                }
              } else if (v == 'clear') {
                await repo.clearChecked(widget.listId);
              } else if (v == 'delete') {
                final ok = await confirmDialog(
                  context,
                  title: l.delete,
                  destructive: true,
                  confirmLabel: l.delete,
                );
                if (ok) {
                  await repo.deleteList(widget.listId);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'rename', child: Text(l.edit)),
              PopupMenuItem(value: 'clear', child: Text(l.clearPurchased)),
              PopupMenuItem(value: 'delete', child: Text(l.delete)),
            ],
          ),
        ],
      ),
      body: ConstrainedContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _add,
                focusNode: _focus,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: l.addItem,
                  prefixIcon: const Icon(Icons.add_rounded),
                ),
                onSubmitted: (_) => _submit(),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final it = items[i];
                  return Dismissible(
                    key: ValueKey(it.id),
                    onDismissed: (_) => repo.deleteItem(it),
                    background: Container(color: AppColors.danger),
                    child: CheckboxListTile(
                      value: it.checked,
                      activeColor: AppColors.accent,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        it.name,
                        style: TextStyle(
                          decoration: it.checked
                              ? TextDecoration.lineThrough
                              : null,
                          color: it.checked
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      onChanged: (_) {
                        Haptics.selection();
                        repo.toggle(it);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
