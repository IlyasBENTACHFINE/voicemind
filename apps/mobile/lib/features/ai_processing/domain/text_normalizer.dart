/// Text normalization helpers shared by the on-device parser.
///
/// [prepare] may change string length (removes Arabic diacritics/tatweel).
/// [fold] is strictly 1:1 per UTF-16 code unit so match offsets found in the
/// folded string can be used to cut the prepared original.
abstract final class TextNormalizer {
  static final _tashkeel = RegExp('[ً-ْٰـ]');
  static final _spaces = RegExp(r'[ \t ]+');

  static String prepare(String input) {
    var s = input.replaceAll(_tashkeel, '');
    s = s
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('،', ',') // Arabic comma
        .replaceAll('؛', ';') // Arabic semicolon
        .replaceAll('؟', '?'); // Arabic question mark
    s = _meridiem(s);
    final buf = StringBuffer();
    for (final c in s.runes) {
      // Arabic-Indic and Eastern Arabic-Indic digits → ASCII.
      if (c >= 0x0660 && c <= 0x0669) {
        buf.writeCharCode(0x30 + c - 0x0660);
      } else if (c >= 0x06F0 && c <= 0x06F9) {
        buf.writeCharCode(0x30 + c - 0x06F0);
      } else if (c == 0x0623 || c == 0x0625 || c == 0x0622) {
        buf.writeCharCode(0x0627); // أ إ آ → ا
      } else {
        buf.writeCharCode(c);
      }
    }
    return buf.toString().replaceAll(_spaces, ' ').trim();
  }

  // "5 p.m." (speech-to-text style) must not be cut at its dots by the
  // sentence splitter. Keep one period only where a new sentence starts.
  static final _meridiemBoundary = RegExp(
    // Case-sensitive on purpose: only a capital (or Arabic) starts a sentence.
    r'\b([aApP])\.\s?[mM]\.(?=\s+[A-Z\u0600-\u06FF]|\s*$)',
  );
  static final _meridiemInline = RegExp(
    r'\b([ap])\.\s?m\.',
    caseSensitive: false,
  );

  static String _meridiem(String s) => s
      .replaceAllMapped(_meridiemBoundary, (m) => '${m[1]}m.')
      .replaceAllMapped(_meridiemInline, (m) => '${m[1]}m');

  static const _foldMap = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
    'œ': 'o',
    'æ': 'a',
    'ÿ': 'y',
    'ى': 'ي',
  };

  /// Lowercases and removes Latin diacritics, 1:1 per code unit.
  static String fold(String prepared) {
    final buf = StringBuffer();
    for (var i = 0; i < prepared.length; i++) {
      final ch = prepared[i];
      final lower = ch.toLowerCase();
      final single = lower.length == 1 ? lower : ch;
      buf.write(_foldMap[single] ?? single);
    }
    final out = buf.toString();
    assert(out.length == prepared.length);
    return out;
  }

  static bool hasArabicScript(String s) => RegExp('[؀-ۿ]').hasMatch(s);

  static String capitalize(String s) {
    final t = s.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  /// Builds a case-insensitive, Unicode-aware keyword regex with word
  /// boundaries that also work for Arabic script and Darija digits (3, 7, 9).
  static RegExp kw(String alternation) => RegExp(
    '(?<![\\p{L}\\p{N}])(?:$alternation)(?![\\p{L}\\p{N}])',
    unicode: true,
    caseSensitive: false,
  );
}
