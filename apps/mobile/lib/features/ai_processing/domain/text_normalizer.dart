/// Text normalization helpers shared by the on-device parser.
///
/// Two levels:
/// * [prepare] produces the text that titles are cut from. It only removes
///   what carries no meaning (Arabic diacritics and tatweel, Arabic
///   punctuation and digits, Persian letter forms that speech-to-text
///   sometimes emits for Arabic). Letters of words, and so names such as
///   «أحمد», are preserved. It may change the string length.
/// * [fold] is the matching form: lowercase, no Latin accents, and the
///   Arabic spelling variants that transcripts mix freely unified
///   (أ إ آ ٱ → ا, ة → ه, ى → ي). It is strictly 1:1 per UTF-16 code unit, so
///   offsets found in the folded string cut the prepared original.
///
/// Every keyword pattern is folded the same way ([foldPattern], applied by
/// [kw] and [rx]) so it can be written in normal spelling.
abstract final class TextNormalizer {
  // Harakat, superscript alef, Quranic marks and tatweel.
  static final _tashkeel = RegExp('[ً-ٰٟۖ-ۭـ]');
  static final _spaces = RegExp('[ \t ​-‏؜]+');
  static final _gluedDigits = RegExp('([ء-ي])(\\d)|(\\d)([ء-ي])');

  static String prepare(String input) {
    var s = input.replaceAll(_tashkeel, '');
    s = s
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('«', '"')
        .replaceAll('»', '"')
        .replaceAll('،', ',') // Arabic comma
        .replaceAll('؛', ';') // Arabic semicolon
        .replaceAll('؟', '?') // Arabic question mark
        .replaceAll('٪', '%')
        .replaceAll('۔', '.');
    s = _meridiem(s);
    final buf = StringBuffer();
    for (final c in s.runes) {
      // Arabic-Indic and Eastern Arabic-Indic digits → ASCII.
      if (c >= 0x0660 && c <= 0x0669) {
        buf.writeCharCode(0x30 + c - 0x0660);
      } else if (c >= 0x06F0 && c <= 0x06F9) {
        buf.writeCharCode(0x30 + c - 0x06F0);
      } else if (c == 0x066B) {
        buf.write('.'); // Arabic decimal separator
      } else if (c == 0x066C) {
        // Arabic thousands separator: dropped.
      } else if (c == 0x06CC) {
        buf.writeCharCode(0x064A); // Persian yeh → ي
      } else if (c == 0x06A9) {
        buf.writeCharCode(0x0643); // Persian kaf → ك
      } else if (c == 0x06C0 || c == 0x06D5) {
        buf.writeCharCode(0x0647); // ۀ ە → ه
      } else {
        buf.writeCharCode(c);
      }
    }
    // Digits glued to Arabic letters ("ل10", "10دالصباح") are separated.
    return buf
        .toString()
        .replaceAllMapped(
          _gluedDigits,
          (m) => m[1] != null ? '${m[1]} ${m[2]}' : '${m[3]} ${m[4]}',
        )
        .replaceAll(_spaces, ' ')
        .trim();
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
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ة': 'ه',
  };

  static final _arabicVariants = RegExp('[أإآٱةى]');

  /// Applies the Arabic part of [fold] to a regex pattern so keywords can
  /// be written in their usual spelling. Only Arabic letters change, so
  /// regex syntax is untouched.
  static String foldPattern(String pattern) =>
      pattern.replaceAllMapped(_arabicVariants, (m) => _foldMap[m[0]!]!);

  /// Left word boundary that also accepts the Arabic conjunctions و / ف
  /// written attached to the word ("وخاصني", "فالصباح").
  static const lb = r'(?:(?<![\p{L}\p{N}])|(?<=(?<![\p{L}\p{N}])[وف]))';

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
  /// The alternation is folded with [foldPattern], and an attached
  /// conjunction (و / ف) before an Arabic keyword is allowed.
  static RegExp kw(String alternation) => RegExp(
    '$lb(?:${foldPattern(alternation)})(?![\\p{L}\\p{N}])',
    unicode: true,
    caseSensitive: false,
  );

  /// A regex whose Arabic letters are folded like [fold] (for patterns that
  /// are matched against folded text).
  static RegExp rx(
    String pattern, {
    bool caseSensitive = true,
    bool multiLine = false,
  }) => RegExp(
    foldPattern(pattern),
    unicode: true,
    caseSensitive: caseSensitive,
    multiLine: multiLine,
  );
}
