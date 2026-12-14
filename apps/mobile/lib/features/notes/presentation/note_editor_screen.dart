import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/markdown_view.dart';
import '../../ai_processing/domain/extraction_models.dart' show kCategories;
import '../data/note_repository.dart';

/// Markdown note editor with autosave (debounced) and preview.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, required this.noteId});
  final String noteId; // 'new' to create

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _tags = TextEditingController();
  String? _id;
  String? _category;
  bool _favorite = false;
  bool _archived = false;
  bool _preview = false;
  bool _loaded = false;
  Timer? _debounce;
  late final NoteRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(noteRepositoryProvider);
    _load();
  }

  Future<void> _load() async {
    if (widget.noteId != 'new') {
      final n = await _repo.watchById(widget.noteId).first;
      if (n != null) {
        _id = n.id;
        _title.text = n.title;
        _body.text = n.body;
        _tags.text = NoteRepository.splitTags(n.tags).join(', ');
        _category = n.category;
        _favorite = n.favorite;
        _archived = n.archived;
        _preview = n.body.isNotEmpty;
      }
    }
    if (mounted) setState(() => _loaded = true);
  }

  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _save);
  }

  Future<void> _save() async {
    final repo = _repo;
    final tags = _tags.text.split(',');
    if (_id == null) {
      if (_title.text.trim().isEmpty && _body.text.trim().isEmpty) return;
      _id = await repo.create(
        title: _title.text,
        body: _body.text,
        tags: tags,
        category: _category,
      );
    } else {
      await repo.save(
        _id!,
        title: _title.text,
        body: _body.text,
        tags: tags,
        category: _category,
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    // Flush pending edits so nothing typed is lost.
    unawaited(_save());
    _title.dispose();
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final repo = _repo;
    if (!_loaded) return const Scaffold(body: SkeletonList());
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: _preview ? l.edit : l.preview,
            icon: Icon(
              _preview ? Icons.edit_outlined : Icons.visibility_outlined,
            ),
            onPressed: () => setState(() => _preview = !_preview),
          ),
          IconButton(
            tooltip: l.favorite,
            icon: Icon(
              _favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _favorite ? AppColors.warning : null,
            ),
            onPressed: () async {
              await _save();
              if (_id == null) return;
              setState(() => _favorite = !_favorite);
              await repo.setFavorite(_id!, _favorite);
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              await _save();
              if (_id == null) return;
              if (v == 'archive') {
                await repo.setArchived(_id!, !_archived);
                if (context.mounted) context.pop();
              } else if (v == 'delete') {
                final id = _id!;
                await repo.softDelete(id);
                _id = null;
                _title.clear();
                _body.clear();
                if (context.mounted) {
                  showSnack(
                    context,
                    l.deleted,
                    action: l.undo,
                    onAction: () => repo.restore(id),
                  );
                  context.pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'archive',
                child: Text(_archived ? l.unarchive : l.archive),
              ),
              PopupMenuItem(value: 'delete', child: Text(l.delete)),
            ],
          ),
        ],
      ),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            TextField(
              controller: _title,
              onChanged: (_) => _changed(),
              style: Theme.of(context).textTheme.headlineSmall,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l.noteTitleHint,
                filled: false,
                border: InputBorder.none,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tags,
                    onChanged: (_) => _changed(),
                    decoration: InputDecoration(
                      hintText: l.tagsHint,
                      labelText: l.tags,
                      prefixIcon: const Icon(Icons.tag_rounded, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.fieldCategory),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('—')),
                      for (final c in kCategories)
                        DropdownMenuItem(value: c, child: Text(l.category(c))),
                    ],
                    onChanged: (v) {
                      setState(() => _category = v);
                      _changed();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            if (_preview)
              GestureDetector(
                onDoubleTap: () => setState(() => _preview = false),
                child: MarkdownView(_body.text),
              )
            else
              TextField(
                controller: _body,
                onChanged: (_) => _changed(),
                maxLines: null,
                minLines: 12,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: l.noteBodyHint,
                  filled: false,
                  border: InputBorder.none,
                ),
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
