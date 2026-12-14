import 'package:timezone/timezone.dart' as tz;

import 'text_normalizer.dart';

/// Result of interpreting temporal expressions in one clause.
class TemporalMatch {
  TemporalMatch();

  DateTime? date; // local calendar date (time part ignored)
  int? hour;
  int? minute;
  String? recurrence; // daily | weekly | monthly | yearly
  bool ambiguous = false;
  String? ambiguityReason;
  final List<(int, int)> spans = []; // [start, end) offsets in clause text

  bool get hasDate => date != null;
  bool get hasTime => hour != null;

  /// True when [date] was not spoken but inferred from a bare time
  /// ("at 4" → today if still ahead, else tomorrow).
  bool dateInferred = false;
  bool get isEmpty => date == null && hour == null && recurrence == null;

  String? get dateString => date == null
      ? null
      : '${date!.year.toString().padLeft(4, '0')}-'
            '${date!.month.toString().padLeft(2, '0')}-'
            '${date!.day.toString().padLeft(2, '0')}';

  String? get timeString => hour == null
      ? null
      : '${hour!.toString().padLeft(2, '0')}:'
            '${(minute ?? 0).toString().padLeft(2, '0')}';
}

/// Deterministic, rule-based interpretation of relative and absolute
/// date/time expressions in English, French, Spanish, Arabic and Moroccan
/// Darija (Latin "Arabizi" and Arabic script).
///
/// All arithmetic is done on calendar fields in the user's IANA timezone,
/// so "tomorrow" is correct across DST transitions, and "in two hours" is
/// computed on the absolute instant then converted back to local time.
/// The reference instant is always supplied by the caller (recording
/// timestamp) — never `DateTime.now()` inside the resolver.
class TemporalResolver {
  TemporalResolver(this.now);

  /// Reference instant in the user's timezone.
  final tz.TZDateTime now;

  DateTime get today => DateTime(now.year, now.month, now.day);

  static final _kw = TextNormalizer.kw;

  // ---- vocabulary ---------------------------------------------------------

  /// weekday (1=Mon..7=Sun) → folded alternatives
  static const Map<int, String> _weekdays = {
    1: r"monday|lundi|lunes|letnin|tnin|lethnin|l'tnin|الاثنين|الاتنين|و?الاثنين|اثنين",
    2: r"tuesday|mardi|martes|tlat|tlata|ttlat|ttlata|الثلاثاء|و?الثلاثاء|ثلاثاء",
    3: r"wednesday|mercredi|miercoles|larb3|larbe3|l'arb3|larbaa|الاربعاء|و?الاربعاء|اربعاء",
    4: r"thursday|jeudi|jueves|lkhmis|lekhmis|khmis|الخميس|و?الخميس|خميس",
    5: r"friday|vendredi|viernes|jem3a|jm3a|ljem3a|jjem3a|joumou3a|الجمعة|و?الجمعة|الجمعه|جمعة|جمعه",
    6: r"saturday|samedi|sabado|sebt|ssebt|essebt|السبت|و?السبت|سبت",
    7: r"sunday|dimanche|domingo|l7ed|lhed|7ed|الاحد|و?الاحد",
  };

  static const Map<int, String> _months = {
    1: r'january|jan|janvier|enero|يناير|جانفي|كانون الثاني',
    2: r'february|feb|fevrier|febrero|فبراير|فيفري|شباط',
    3: r'march|mars|marzo|مارس|اذار',
    4: r'april|apr|avril|abril|ابريل|افريل|نيسان',
    5: r'may|mai|mayo|ماي|مايو|ايار',
    6: r'june|jun|juin|junio|يونيو|يونيه|جوان|حزيران',
    7: r'july|jul|juillet|julio|يوليوز|يوليو|جويلية|تموز',
    8: r'august|aug|aout|agosto|غشت|اغسطس|اوت|اب',
    9: r'september|sept|sep|septembre|septiembre|شتنبر|سبتمبر|ايلول',
    10: r'october|oct|octobre|octubre|اكتوبر|تشرين الاول',
    11: r'november|nov|novembre|noviembre|نونبر|نوفمبر|تشرين الثاني',
    12: r'december|dec|decembre|diciembre|دجنبر|ديسمبر|كانون الاول',
  };

  static const Map<String, int> _numberWords = {
    'one': 1,
    'a': 1,
    'an': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'fifteen': 15,
    'twenty': 20,
    'thirty': 30,
    'half an': 0,
    'un': 1,
    'une': 1,
    'deux': 2,
    'trois': 3,
    'quatre': 4,
    'cinq': 5,
    'dix': 10,
    'quinze': 15,
    'vingt': 20,
    'trente': 30,
    'uno': 1,
    'una': 1,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'diez': 10,
    'wa7ed': 1,
    'wahed': 1,
    'jouj': 2,
    'jooj': 2,
    'tlata': 3,
    'rb3a': 4,
    'khamsa': 5,
    'ساعة': 1,
    'ساعتين': 2,
    'يوم': 1,
    'يومين': 2,
  };

  static final _unitMinutes = _kw(
    r'minutes?|mins?|minutos?|دقائق|دقيقة|d9aye9|d9i9a',
  );
  static final _unitHours = _kw(
    r'hours?|hrs?|heures?|horas?|sa3at|sa3a|ساعات|ساعة|ساعتين',
  );
  static final _unitDays = _kw(
    r'days?|jours?|dias?|iyam|ayam|nhar|ايام|يوم|يومين',
  );
  static final _unitWeeks = _kw(
    r'weeks?|semaines?|semanas?|simanat|simana|اسابيع|اسبوع|اسبوعين',
  );

  // ---- public API ----------------------------------------------------------

  /// Interprets [prepared] (output of [TextNormalizer.prepare]).
  TemporalMatch resolve(String prepared) {
    final f = TextNormalizer.fold(prepared);
    final m = TemporalMatch();
    _recurrence(f, m);
    _relativeOffset(f, m);
    if (!m.hasDate) _explicitDate(f, m);
    if (!m.hasDate) _relativeDay(f, m);
    if (!m.hasDate) _weekday(f, m);
    if (!m.hasDate) _periods(f, m);
    if (!m.hasTime) _time(f, m);
    if (!m.hasTime) _partOfDay(f, m);
    if (m.hasTime && !m.hasDate && m.recurrence == null) {
      final ahead = m.hour! * 60 + m.minute! > now.hour * 60 + now.minute;
      m.date = ahead ? today : _addDays(today, 1);
      m.dateInferred = true;
    }
    return m;
  }

  // ---- matchers -----------------------------------------------------------

  void _add(TemporalMatch m, Match x) => m.spans.add((x.start, x.end));

  bool _overlaps(TemporalMatch m, Match x) =>
      m.spans.any((s) => x.start < s.$2 && s.$1 < x.end);

  DateTime _addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  DateTime _nextWeekday(int weekday, {bool allowToday = false}) {
    var delta = (weekday - today.weekday) % 7;
    if (delta == 0 && !allowToday) delta = 7;
    return _addDays(today, delta);
  }

  void _recurrence(String f, TemporalMatch m) {
    for (final e in _weekdays.entries) {
      final x = _kw(
        '(?:every|each|chaque|tous les|toutes les|cada|kol|koll|كل)\\s+(?:يوم\\s+|nhar\\s+)?(?:${e.value})s?',
      ).firstMatch(f);
      if (x != null) {
        m.recurrence = 'weekly';
        m.date = _nextWeekday(e.key, allowToday: true);
        _add(m, x);
        return;
      }
    }
    final rules = <String, String>{
      'daily': r'every ?day|daily|each day|every morning|every evening|every night|chaque jour|tous les jours|tous les matins|tous les soirs|cada dia|todos los dias|kol nhar|koll nhar|kol youm|كل يوم|يوميا|كل صباح|كل ليلة',
      'weekly': r'every week|weekly|each week|chaque semaine|toutes les semaines|cada semana|kol simana|كل اسبوع|اسبوعيا',
      'monthly': r'every month|monthly|each month|chaque mois|tous les mois|cada mes|kol chher|kol chhar|كل شهر|شهريا',
      'yearly': r'every year|yearly|annually|each year|chaque annee|tous les ans|cada ano|kol 3am|كل سنة|كل عام|سنويا',
    };
    for (final e in rules.entries) {
      final x = _kw(e.value).firstMatch(f);
      if (x != null) {
        m.recurrence = e.key;
        _add(m, x);
        return;
      }
    }
  }

  int? _num(String token) {
    final t = token.trim();
    return int.tryParse(t) ?? _numberWords[t];
  }

  void _relativeOffset(String f, TemporalMatch m) {
    // "in 2 hours", "dans 3 jours", "en 2 horas", "f 2 sa3at", "من بعد ساعتين", "بعد 3 ايام"
    final re = RegExp(
      r"(?<![\p{L}\p{N}])(?:in|within|dans|en|f|fi|men ba3d|mn b3d|ba3d|من بعد|بعد|خلال)\s+"
      r"(?:(\d{1,3}|[\p{L}0-9']+(?: an)?)\s+)?"
      r"(minutes?|mins?|minutos?|d9aye9|d9i9a|hours?|hrs?|heures?|horas?|sa3at|sa3a|days?|jours?|dias?|iyam|ayam|weeks?|semaines?|semanas?|simanat|simana|دقائق|دقيقة|ساعات|ساعة|ساعتين|ايام|يوم|يومين|اسابيع|اسبوع|اسبوعين)"
      r"(?![\p{L}\p{N}])",
      unicode: true,
    );
    final x = re.firstMatch(f);
    if (x == null) return;
    final unit = x.group(2)!;
    var n = x.group(1) == null ? 1 : _num(x.group(1)!);
    if (unit == 'ساعتين' || unit == 'يومين' || unit == 'اسبوعين') n = 2;
    if (x.group(1) == 'half an' && _unitHours.hasMatch(unit)) {
      _setInstant(m, now.add(const Duration(minutes: 30)));
      _add(m, x);
      return;
    }
    if (n == null) return;
    if (_unitMinutes.hasMatch(unit)) {
      _setInstant(m, now.add(Duration(minutes: n)));
    } else if (_unitHours.hasMatch(unit)) {
      _setInstant(m, now.add(Duration(hours: n)));
    } else if (_unitDays.hasMatch(unit)) {
      m.date = _addDays(today, n);
    } else if (_unitWeeks.hasMatch(unit)) {
      m.date = _addDays(today, 7 * n);
    } else {
      return;
    }
    _add(m, x);
  }

  void _setInstant(TemporalMatch m, tz.TZDateTime t) {
    m.date = DateTime(t.year, t.month, t.day);
    m.hour = t.hour;
    m.minute = t.minute;
  }

  void _explicitDate(String f, TemporalMatch m) {
    // ISO yyyy-mm-dd
    var x = RegExp(r'(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)').firstMatch(f);
    if (x != null) {
      final d = _safeDate(
        int.parse(x.group(1)!),
        int.parse(x.group(2)!),
        int.parse(x.group(3)!),
      );
      if (d != null) {
        m.date = d;
        _add(m, x);
        return;
      }
    }
    // dd/mm(/yyyy) — day-first (used in FR, MA, UK, ES, AR). US speakers
    // rarely dictate slashed dates; ambiguous cases are flagged.
    x = RegExp(r'(?<![\d:])(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?(?![\d:])')
        .firstMatch(f);
    if (x != null) {
      final a = int.parse(x.group(1)!);
      final b = int.parse(x.group(2)!);
      var y = x.group(3) == null ? null : int.parse(x.group(3)!);
      if (y != null && y < 100) y += 2000;
      final usOrder = b > 12 && a <= 12; // "12/28" can only be month/day
      final day = usOrder ? b : a;
      final month = usOrder ? a : b;
      if (month <= 12 && day <= 31) {
        final d = _withYear(day, month, y);
        if (d != null) {
          m.date = d;
          if (!usOrder && a <= 12 && a != b) {
            m.ambiguous = true;
            m.ambiguityReason = 'day/month order';
          }
          _add(m, x);
          return;
        }
      }
    }
    for (final e in _months.entries) {
      final names = e.value;
      // "15 décembre", "le 15 decembre 2026", "15 de diciembre", "15 دجنبر"
      x = RegExp(
        '(?<![\\p{L}\\p{N}])(?:le |el |on the |the )?(\\d{1,2})(?:st|nd|rd|th|er)?\\s+(?:de |of )?(?:$names)(?![\\p{L}])(?:\\s+(\\d{4}))?',
        unicode: true,
      ).firstMatch(f);
      if (x != null) {
        final d = _withYear(
          int.parse(x.group(1)!),
          e.key,
          x.group(2) == null ? null : int.parse(x.group(2)!),
        );
        if (d != null) {
          m.date = d;
          _add(m, x);
          return;
        }
      }
      // "December 15", "on december 15th, 2026"
      x = RegExp(
        '(?<![\\p{L}\\p{N}])(?:on )?(?:$names)\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?(?![\\p{N}])(?:,?\\s+(\\d{4}))?',
        unicode: true,
      ).firstMatch(f);
      if (x != null) {
        final d = _withYear(
          int.parse(x.group(1)!),
          e.key,
          x.group(2) == null ? null : int.parse(x.group(2)!),
        );
        if (d != null) {
          m.date = d;
          _add(m, x);
          return;
        }
      }
    }
    // "on the 15th", "le 15" (day of current/next month)
    x = RegExp(
      r'(?<![\p{L}\p{N}])(?:on the|the|le|el dia|nhar)\s+(\d{1,2})(?:st|nd|rd|th|er)?(?![\p{N}:h])(?!\s*(?:h|heures?|am|pm|hours?|minutes?|jours?|days?|%))',
      unicode: true,
    ).firstMatch(f);
    if (x != null) {
      final day = int.parse(x.group(1)!);
      if (day >= 1 && day <= 31) {
        var d = _safeDate(today.year, today.month, day);
        if (d == null || d.isBefore(today)) {
          d = _safeDate(today.year, today.month + 1, day);
        }
        if (d != null) {
          m.date = d;
          _add(m, x);
        }
      }
    }
  }

  DateTime? _withYear(int day, int month, int? year) {
    if (year != null) return _safeDate(year, month, day);
    final d = _safeDate(today.year, month, day);
    if (d == null) return null;
    // A date without a year that already passed refers to next year.
    return d.isBefore(today) ? _safeDate(today.year + 1, month, day) : d;
  }

  DateTime? _safeDate(int y, int mo, int d) {
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, mo, d);
    return dt.month == ((mo - 1) % 12) + 1 ? dt : null;
  }

  void _relativeDay(String f, TemporalMatch m) {
    final rules = <int, String>{
      2: r"day after tomorrow|apres-demain|apres demain|pasado manana|ba3d ghda|bad ghda|b3d ghda|بعد غد|بعد غدا|بعد الغد|بعد بكرة",
      1: r"tomorrow|tmrw|demain|ghda|ghedda|gheda|ghedwa|غدا|و?غدا|بكرة|بكره|الغد",
      0: r"today|tonight|this evening|this morning|this afternoon|aujourd'hui|aujourd hui|ce soir|ce matin|cet apres-midi|hoy|esta noche|esta tarde|lyoum|lyouma|had lyoum|had l3chiya|lyoum f lil|اليوم|الليلة|هذا المساء",
    };
    for (final e in rules.entries) {
      final x = _kw(e.value).firstMatch(f);
      if (x != null) {
        m.date = _addDays(today, e.key);
        // Keep the "tonight/this evening" words as part-of-day hints.
        if (!RegExp(
          r'night|evening|morning|afternoon|soir|matin|apres-midi|noche|tarde|l3chiya|lil|الليلة|المساء',
        ).hasMatch(x.group(0)!)) {
          _add(m, x);
        }
        return;
      }
    }
    // Spanish "mañana" = tomorrow unless used as "la/por la mañana" (morning).
    final x = _kw(r'manana').firstMatch(f);
    if (x != null) {
      final before = f.substring(0, x.start);
      if (!RegExp(r'(?:la|por la|de la|esta)\s*$').hasMatch(before)) {
        m.date = _addDays(today, 1);
        _add(m, x);
      }
    }
  }

  void _weekday(String f, TemporalMatch m) {
    for (final e in _weekdays.entries) {
      final x = RegExp(
        '(?<![\\p{L}\\p{N}])(?:(next|this|coming|on|ce|le|prochain|el|este|el proximo|had|nhar|يوم|القادم)\\s+)?(?:${e.value})(?:\\s+(prochain|que viene|proximo|jay|القادم|المقبل|next week))?(?![\\p{L}\\p{N}])',
        unicode: true,
      ).firstMatch(f);
      if (x != null) {
        final pre = x.group(1) ?? '';
        final post = x.group(2) ?? '';
        final isThis =
            pre == 'this' || pre == 'ce' || pre == 'este' || pre == 'had';
        var d = _nextWeekday(e.key, allowToday: isThis);
        if (post == 'next week') {
          d = _addDays(d, d.difference(today).inDays < 7 ? 7 : 0);
        }
        m.date = d;
        _add(m, x);
        return;
      }
    }
  }

  void _periods(String f, TemporalMatch m) {
    var x = _kw(
      r"(?:before |by |until )?(?:the )?end of (?:the |this )?week|(?:d'ici |avant )?(?:la )?fin de (?:la |cette )?semaine|(?:antes del? )?(?:el )?fin de semana|qbel ma tsali simana|nhayat simana|(?:قبل )?نهاية (?:هذا )?الاسبوع",
    ).firstMatch(f);
    if (x != null) {
      final wd = today.weekday;
      m.date = wd <= 5 ? _addDays(today, 5 - wd) : today;
      _add(m, x);
      return;
    }
    x = _kw(
      r'(?:this |the )?weekend|ce week-end|ce weekend|le week-end|el fin de semana|wikand|ويكند|عطلة نهاية الاسبوع',
    ).firstMatch(f);
    if (x != null) {
      m.date = today.weekday == 7 ? today : _nextWeekday(6, allowToday: true);
      _add(m, x);
      return;
    }
    x = _kw(
      r"next week|la semaine prochaine|semaine prochaine|la semana que viene|la proxima semana|simana jaya|ssimana jaya|الاسبوع القادم|الاسبوع المقبل|السيمانة الجاية",
    ).firstMatch(f);
    if (x != null) {
      m.date = _nextWeekday(1);
      m.ambiguous = true;
      m.ambiguityReason = 'day not specified';
      _add(m, x);
      return;
    }
    x = _kw(
      r"(?:by |before |until )?(?:the )?end of (?:the |this )?month|(?:d'ici |avant )?(?:la )?fin du mois|fin de mes|akhir chhar|نهاية الشهر|اخر الشهر",
    ).firstMatch(f);
    if (x != null) {
      m.date = DateTime(today.year, today.month + 1, 0);
      _add(m, x);
      return;
    }
    x = _kw(
      r"next month|le mois prochain|mois prochain|el mes que viene|el proximo mes|chhar jay|chher jay|الشهر القادم|الشهر المقبل",
    ).firstMatch(f);
    if (x != null) {
      m.date = DateTime(today.year, today.month + 1, 1);
      m.ambiguous = true;
      m.ambiguityReason = 'day not specified';
      _add(m, x);
    }
  }

  static const _pmMarkers =
      r'pm|p\.m\.|p m|du soir|de l.apres-midi|de la tarde|de la noche|dl3chiya|d l3chiya|dyal l3chiya|l3chiya|f l3chiya|dlil|dyal lil|f lil|bellil|مساء|مساءا|ليلا|في المساء|العشية|evening|at night|in the evening|in the afternoon|ce soir|tonight';
  static const _amMarkers =
      r'am|a\.m\.|a m|du matin|de la manana|dsba7|d sba7|dyal sba7|dyal sbah|sba7|sbah|f sba7|صباحا|صباح|في الصباح|in the morning|ce matin|this morning';

  /// After `f <n>` (Darija "at N") only accept the hour when the clause
  /// ends or continues with a separator, so "f 2 jours" stays a duration.
  static final _fTimeTail = RegExp(
    r'^\s*(?:$|[,.;!?]|w\s|o\s|m3a\s|و)',
    unicode: true,
  );

  /// Arabic / Darija hour words: "الساعة العاشرة", "فالعشرة".
  static const _arabicHours = <String, int>{
    'الحادية عشرة': 11,
    'الثانية عشرة': 12,
    'الواحدة': 1,
    'الوحدة': 1,
    'الثانية': 2,
    'جوج': 2,
    'الثالثة': 3,
    'الثلاثة': 3,
    'الرابعة': 4,
    'الربعة': 4,
    'الخامسة': 5,
    'الخمسة': 5,
    'السادسة': 6,
    'الستة': 6,
    'السابعة': 7,
    'السبعة': 7,
    'الثامنة': 8,
    'الثمنية': 8,
    'التاسعة': 9,
    'التسعة': 9,
    'العاشرة': 10,
    'العشرة': 10,
    'الحضاش': 11,
    'الطناش': 12,
  };

  bool _arabicHourWord(String f, TemporalMatch m) {
    for (final e in _arabicHours.entries) {
      final x = RegExp(
        '(?:الساعة\\s+|على\\s+الساعة\\s+|في\\s+|ف\\s?)${e.key}(?:\\s*(?:و\\s?نصف|و\\s?نص))?(?:\\s*($_pmMarkers|$_amMarkers))?(?![\\p{L}])',
        unicode: true,
      ).firstMatch(f);
      if (x == null || _overlaps(m, x)) continue;
      final half = RegExp(r'نصف|نص').hasMatch(x.group(0)!);
      _setTime(m, e.value, half ? 30 : 0, x.group(1), f);
      _add(m, x);
      return true;
    }
    return false;
  }

  void _time(String f, TemporalMatch m) {
    if (TextNormalizer.hasArabicScript(f) && _arabicHourWord(f, m)) return;
    var x = _kw(r'noon|midday|midi|mediodia|f nos nhar|الظهر|منتصف النهار')
        .firstMatch(f);
    if (x != null) {
      m.hour = 12;
      m.minute = 0;
      _add(m, x);
      return;
    }
    x = _kw(r'midnight|minuit|medianoche|nos lil|منتصف الليل').firstMatch(f);
    if (x != null) {
      m.hour = 0;
      m.minute = 0;
      _add(m, x);
      return;
    }
    // hh:mm / hhhmm / hh.mm with optional am/pm and connectors.
    final full = RegExp(
      '(?<![\\p{L}\\p{N}])(?:(?:at|@|a|vers|des|3la|ala|a las|a la|على الساعة|الساعة|f|m3a|on)\\s+)?(\\d{1,2})(?::|h|\\.)(\\d{2})(?:\\s*(?:h|hrs)?)?(?:\\s*($_pmMarkers|$_amMarkers))?(?![\\p{L}\\p{N}])',
      unicode: true,
    ).firstMatch(f);
    if (full != null && !_overlaps(m, full)) {
      final h = int.parse(full.group(1)!);
      final mi = int.parse(full.group(2)!);
      if (h <= 23 && mi <= 59) {
        _setTime(m, h, mi, full.group(3), f);
        _add(m, full);
        return;
      }
    }
    // "10 AM", "at 10", "à 10 heures", "10h", "a las 10", "الساعة 10", "3la 10"
    final bare = RegExp(
      '(?<![\\p{L}\\p{N}:/.])(?:(at|around|vers|a|des|3la|ala|a las|a la|على الساعة|الساعة|m3a|f|on)\\s+)?(\\d{1,2})(?:\\s*(h(?![\\p{L}])|heures?|hrs?|o.clock|ساعة))?(?:\\s*(?:et demie|y media|o nos|ونصف|و نص))?(?:\\s*($_pmMarkers|$_amMarkers))?(?![\\p{L}\\p{N}:/.])',
      unicode: true,
    );
    for (final b in bare.allMatches(f)) {
      final connector = b.group(1);
      final unit = b.group(3);
      final marker = b.group(4);
      final h = int.parse(b.group(2)!);
      // Require a connector, unit or am/pm so bare numbers ("2 eggs") are
      // never mistaken for times.
      if (connector == null && unit == null && marker == null) continue;
      if (connector == 'f' &&
          unit == null &&
          marker == null &&
          !_fTimeTail.hasMatch(f.substring(b.end))) {
        continue;
      }
      if (connector == 'on' && marker == null) continue;
      if (h > 23 || _overlaps(m, b)) continue;
      final half = RegExp(r'et demie|y media|o nos|ونصف|و نص')
          .hasMatch(b.group(0)!);
      _setTime(m, h, half ? 30 : 0, marker, f);
      _add(m, b);
      return;
    }
  }

  void _setTime(TemporalMatch m, int h, int mi, String? marker, String f) {
    var hour = h;
    final isPm =
        (marker != null && RegExp('^(?:$_pmMarkers)\$').hasMatch(marker)) ||
        (marker == null &&
            _kw(
              r'tonight|this evening|ce soir|esta noche|l3chiya|f lil|الليلة|مساء|المساء',
            ).hasMatch(f));
    final isAm =
        marker != null && RegExp('^(?:$_amMarkers)\$').hasMatch(marker);
    if (isPm && hour < 12) hour += 12;
    if (isAm && hour == 12) hour = 0;
    if (!isPm && !isAm && hour >= 1 && hour <= 6) {
      // "at 3" without am/pm: people almost always mean the afternoon.
      hour += 12;
    }
    m.hour = hour;
    m.minute = mi;
  }

  void _partOfDay(String f, TemporalMatch m) {
    final parts = <int, String>{
      9: r'this morning|in the morning|tomorrow morning|ce matin|demain matin|le matin|por la manana|f sba7|sba7|صباحا|في الصباح',
      15: r'this afternoon|in the afternoon|cet apres-midi|l.apres-midi|por la tarde|ba3d dohr|بعد الظهر',
      19: r'this evening|in the evening|tonight|ce soir|le soir|esta noche|por la noche|l3chiya|f lil|الليلة|مساء|في المساء',
    };
    for (final e in parts.entries) {
      final x = _kw(e.value).firstMatch(f);
      if (x != null) {
        m.hour = e.key;
        m.minute = 0;
        m.date ??= today;
        _add(m, x);
        return;
      }
    }
  }
}
