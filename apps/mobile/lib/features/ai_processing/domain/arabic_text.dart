import 'text_normalizer.dart';

/// Arabic and Moroccan Darija helpers for the on-device parser (rules, not
/// AI). Patterns are written in normal spelling and matched on
/// [TextNormalizer.fold]ed text.
abstract final class ArabicText {
  /// Words that start with و as part of the word, so that the و must not be
  /// read as the conjunction "and" (written attached in Arabic). Listed
  /// without that leading و, in folded spelling.
  static const _woWordStems = <String>[
    'رق', 'رقه', 'راق', 'رقات', // paper
    'رد', 'رده', 'رود', // flowers
    'زن', 'زير', 'زاره', // weight, minister, ministry
    'قت', 'قتاش', 'قيت', // time, when (Darija)
    'جبه', 'جبات', 'جه', // meal, face
    'ساده', 'سط', 'سيله', 'سخ', // pillow, middle, means, dirty
    'صفه', 'صل', 'صوله', 'ظيفه', 'ضوء', // recipe, receipt, job
    'لد', 'لدي', 'لاد', 'ليد', // child, my son, children
    'الد', 'الده', 'الدي', 'الدتي', 'الدين', 'الي', // parents, governor
    'ثيقه', 'ثائق', 'كاله', 'طن', 'حده', 'حيد', 'قود', 'شاح',
    'يفي', 'اتساب', 'اد', 'ادي', 'عد', 'رشه', 'راء', 'رث',
    'اش', 'الو', 'لا', 'خا', 'اخا', 'احد', 'يكند', 'يكاند',
    // Clock fractions: «العاشرة والنصف», «الثالثة وربع».
    'النصف', 'النص', 'نص', 'نصف', 'الربع', 'ربع', 'الثلث', 'ثلث',
  ];

  /// Negative lookahead (to place right after a consumed «و») that rejects
  /// the words above.
  static final String notWoWord =
      '(?!(?:${_woWordStems.join('|')})(?![\\p{L}]))';

  /// Lowercase/fold helper.
  static String _f(String s) => TextNormalizer.fold(s);

  static final _future = r'(?:(?:غادي|غا|غن|راني\s+غادي|سوف)\s+)?';
  static final _particle = r'(?:(?:ان|باش|بش)\s+)?';

  /// Darija and MSA verbs that start a dictated task, mapped to the
  /// standard-Arabic verbal noun used as the item title. Only the verb is
  /// replaced: objects and names are kept as spoken.
  static final List<(RegExp, String, _Obj)> _verbs = [
    (
      _verb(
        'نعيط|نعيطو|عيط|نتصل|اتصل|نتاصل|اتاصل|نكلم|كلم|اكلم|نتكلم\\s+مع|نهضر\\s+مع',
      ),
      'الاتصال',
      _Obj.callee,
    ),
    (
      _verb('نمشي|نمشيو|نمشيوا|نروح|اذهب|نذهب|امشي|غانمشي|غنمشي'),
      'الذهاب',
      _Obj.destination,
    ),
    (_verb('نوجد|نوجدو|نحضر|نجهز|اجهز'), 'تحضير', _Obj.plain),
    (_verb('نخلص|نخلصو|خلص|ندفع|ادفع'), 'دفع', _Obj.plain),
    (_verb('نصيفط|نصيفطو|صيفط|نرسل|ارسل|نبعث|ابعث'), 'إرسال', _Obj.plain),
    (_verb('نراجع|اراجع|راجع'), 'مراجعة', _Obj.plain),
    (_verb('نقرا|اقرا|نقرأ|اقرأ'), 'قراءة', _Obj.plain),
    (_verb('ندرس|ادرس'), 'دراسة', _Obj.plain),
    (_verb('نكتب|اكتب'), 'كتابة', _Obj.plain),
    (_verb('نصلح|اصلح|نصاوب|نقاد'), 'إصلاح', _Obj.plain),
    (_verb('ننقي|ننظف|انظف|نسيق'), 'تنظيف', _Obj.plain),
    (_verb('نحجز|احجز'), 'حجز', _Obj.plain),
    (_verb('نسالي|نكمل|اكمل|ننهي|انهي'), 'إنهاء', _Obj.plain),
    (_verb('نرد\\s+على|ارد\\s+على|نجاوب|اجيب\\s+على'), 'الرد على', _Obj.plain),
    (_verb('نجيب|اجيب'), 'إحضار', _Obj.plain),
    (_verb('نزور|ازور'), 'زيارة', _Obj.plain),
    (_verb('ناخد|ناخذ|اخذ|اخد'), 'أخذ', _Obj.plain),
    (_verb('نجدد|اجدد'), 'تجديد', _Obj.plain),
    (_verb('نسجل|اسجل'), 'تسجيل', _Obj.plain),
    (_verb('نطبع|اطبع'), 'طباعة', _Obj.plain),
    (_verb('نقلب\\s+على|ابحث\\s+عن|نبحث\\s+عن'), 'البحث عن', _Obj.plain),
    (_verb('نخدم\\s+على|اشتغل\\s+على|نشتغل\\s+على'), 'العمل على', _Obj.plain),
    (_verb('نتعلم|اتعلم'), 'تعلم', _Obj.plain),
    (_verb('نطفي|طفي|اطفئ|نطفئ'), 'إطفاء', _Obj.plain),
    (_verb('نشعل|شعل|اشعل'), 'تشغيل', _Obj.plain),
    (_verb('نسقي|اسقي'), 'سقي', _Obj.plain),
    (_verb('نغسل|اغسل|نصبن'), 'غسل', _Obj.plain),
    (_verb('نطيب|اطبخ|نطبخ'), 'طهي', _Obj.plain),
    (_verb('نبدل|ابدل|نغير|اغير'), 'تغيير', _Obj.plain),
    (_verb('نعطي|اعطي'), 'إعطاء', _Obj.plain),
    (_verb('نسول|اسال|نسال'), 'سؤال', _Obj.plain),
    (_verb('نشوف|نتشاور\\s+مع'), 'مراجعة', _Obj.plain),
    (_verb('نوقع|اوقع'), 'توقيع', _Obj.plain),
  ];

  static RegExp _verb(String alternation) => RegExp(
    TextNormalizer.foldPattern(
      '^$_future$_particle(?:$alternation)(?![\\p{L}])\\s*',
    ),
    unicode: true,
  );

  /// Darija kinship words → standard Arabic (only right after a rewritten
  /// verb, e.g. «نعيط لمراتي» → «الاتصال بزوجتي»). Names are never touched.
  static final Map<String, String> _kin = {
    for (final e in const {
      'مراتي': 'زوجتي',
      'مرتي': 'زوجتي',
      'راجلي': 'زوجي',
      'ماما': 'أمي',
      'مامي': 'أمي',
      'بابا': 'أبي',
      'بابي': 'أبي',
      'خويا': 'أخي',
      'ختي': 'أختي',
      'صاحبي': 'صديقي',
      'صاحبتي': 'صديقتي',
    }.entries)
      _f(e.key): e.value,
  };

  static final _callPrep = RegExp(
    TextNormalizer.foldPattern(
      r'^(?:على\s+|مع\s+|ل\s+|ب\s+|لعند\s+|ل(?=\S)|ب(?=\S))',
    ),
    unicode: true,
  );
  static final _goPrep = RegExp(
    TextNormalizer.foldPattern(r'^(?:لعند\s+|عند\s+|الى\s+|ل\s+|ل(?=\S))'),
    unicode: true,
  );

  /// Rewrites a Darija/MSA verb-first task title into a standard-Arabic
  /// noun phrase: «نوجد درس الذكاء الاصطناعي» → «تحضير درس الذكاء
  /// الاصطناعي», «نعيط لمراتي» → «الاتصال بزوجتي». Titles that do not start
  /// with a known verb are returned unchanged.
  static String standardTitle(String title) {
    final t = title.trim();
    final f = _f(t);
    for (final (re, noun, obj) in _verbs) {
      final m = re.firstMatch(f);
      if (m == null) continue;
      var rest = t.substring(m.end).trim();
      if (rest.isEmpty) return noun;
      switch (obj) {
        case _Obj.callee:
          // «للبنكة» = لـ + البنكة.
          if (_f(rest).startsWith('لل')) {
            return '$noun بال${rest.substring(2)}';
          }
          final p = _callPrep.firstMatch(_f(rest));
          if (p != null) rest = rest.substring(p.end).trim();
          rest = _kinship(rest);
          final latin = RegExp('^[A-Za-z]').hasMatch(rest);
          return latin ? '$noun بـ $rest' : '$noun ب$rest';
        case _Obj.destination:
          // «للطبيب» = لـ + الطبيب.
          if (_f(rest).startsWith('لل')) {
            return '$noun إلى ال${rest.substring(2)}';
          }
          final p = _goPrep.firstMatch(_f(rest));
          if (p != null) rest = rest.substring(p.end).trim();
          return '$noun إلى ${_kinship(rest)}';
        case _Obj.plain:
          return '$noun $rest';
      }
    }
    return t;
  }

  /// Whether [folded] starts with one of the task verbs above (used to
  /// split «… وننقي الدار» into a separate task).
  static bool startsWithVerb(String folded) =>
      _verbs.any((v) => v.$1.hasMatch(folded.trimLeft()));

  static String _kinship(String rest) {
    final first = rest.split(RegExp(r'\s+')).first;
    final mapped = _kin[_f(first)];
    return mapped == null ? rest : rest.replaceFirst(first, mapped);
  }
}

enum _Obj { callee, destination, plain }
