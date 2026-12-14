import 'package:material_ui/material_ui.dart';

/// Minimal, dependency-free Markdown renderer for note previews.
/// Supports: # headings, - / * bullets, 1. lists, - [ ] / - [x] checkboxes,
/// > quotes, `code`, **bold**, *italic*, and paragraphs.
class MarkdownView extends StatelessWidget {
  const MarkdownView(this.source, {super.key});
  final String source;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final blocks = <Widget>[];
    for (final raw in source.split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        blocks.add(const SizedBox(height: 8));
        continue;
      }
      final h = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(line);
      if (h != null) {
        final style = switch (h.group(1)!.length) {
          1 => t.headlineSmall,
          2 => t.titleLarge,
          _ => t.titleMedium,
        };
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Semantics(
              header: true,
              child: Text.rich(inline(h.group(2)!, style), style: style),
            ),
          ),
        );
        continue;
      }
      final cb = RegExp(r'^\s*[-*]\s+\[( |x|X)\]\s+(.*)$').firstMatch(line);
      if (cb != null) {
        final checked = cb.group(1)!.toLowerCase() == 'x';
        blocks.add(
          _row(
            Icon(
              checked
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 18,
              color: cs.primary,
            ),
            Text.rich(
              inline(cb.group(2)!, t.bodyLarge),
              style: t.bodyLarge?.copyWith(
                decoration: checked ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        );
        continue;
      }
      final b = RegExp(r'^\s*[-*•]\s+(.*)$').firstMatch(line);
      if (b != null) {
        blocks.add(
          _row(
            Text('•', style: t.bodyLarge),
            Text.rich(inline(b.group(1)!, t.bodyLarge)),
          ),
        );
        continue;
      }
      final n = RegExp(r'^\s*(\d+)[.)]\s+(.*)$').firstMatch(line);
      if (n != null) {
        blocks.add(
          _row(
            Text('${n.group(1)}.', style: t.bodyLarge),
            Text.rich(inline(n.group(2)!, t.bodyLarge)),
          ),
        );
        continue;
      }
      final q = RegExp(r'^>\s?(.*)$').firstMatch(line);
      if (q != null) {
        blocks.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsetsDirectional.only(start: 12),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: cs.primary, width: 3),
              ),
            ),
            child: Text.rich(
              inline(q.group(1)!, t.bodyLarge),
              style: t.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        );
        continue;
      }
      blocks.add(Text.rich(inline(line, t.bodyLarge), style: t.bodyLarge));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks,
    );
  }

  Widget _row(Widget lead, Widget body) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: lead),
        Expanded(child: body),
      ],
    ),
  );

  /// Inline formatting: **bold**, *italic*, `code`.
  static TextSpan inline(String text, TextStyle? base) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)');
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      final s = m.group(0)!;
      if (s.startsWith('**')) {
        spans.add(
          TextSpan(
            text: s.substring(2, s.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (s.startsWith('`')) {
        spans.add(
          TextSpan(
            text: s.substring(1, s.length - 1),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontFamilyFallback: ['Menlo', 'Courier'],
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: s.substring(1, s.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(children: spans);
  }
}
