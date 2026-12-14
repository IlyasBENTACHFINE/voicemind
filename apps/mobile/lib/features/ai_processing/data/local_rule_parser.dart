import 'package:timezone/timezone.dart' as tz;

import '../domain/extraction_models.dart';
import '../domain/temporal_resolver.dart';
import '../domain/text_normalizer.dart';

/// On-device, rule-based extractor. NOT AI.
///
/// Used (a) in demo mode, (b) when the user is offline and chooses to
/// organize typed text immediately, and (c) as a fallback if the cloud
/// pipeline is unavailable. Results are always labelled as coming from the
/// "basic offline parser" in the UI. Quality is measured against
/// `supabase/tests/eval/extraction_cases.json` in
/// `test/features/ai_processing/eval_dataset_test.dart`.
class LocalRuleParser {
  LocalRuleParser({required this.timezone});

  final String timezone;

  static final _kw = TextNormalizer.kw;

  // ---- vocabulary (folded: lowercase, no Latin diacritics) -----------------

  static final _reminder = _kw(
    r"remind me(?: to| about| that)?|reminder(?: to)?|don'?t forget(?: to)?|do not forget(?: to)?|rappelle[- ]moi(?: de| d'| que)?|rappelle moi(?: de)?|n'oublie pas(?: de| d')?|fais-moi penser a|recuerdame(?: que)?|no olvides|fakarni(?: b| bach| nchouf)?|fekkarni(?: b| bach)?|fkarni(?: b| bach)?|matnsach|ma tnsach|ذكرني(?: ب| بان| ان)?|لا تنس(?:ى)?(?: ان)?|تذكير(?: ب)?",
  );
  static final _shopping = _kw(
    r"buy|purchase|pick up some|grab some|get some|acheter|achete|j'achete|prendre du|prendre des|comprar|compra|nchri|nechri|nchriw|chri|nechriw|nqdi|nt9eda|نشري|اشتري|اشتر|شراء|نشتري",
  );
  static final _shoppingContext = _kw(
    r"shopping list|grocery list|groceries|liste de courses|les courses|faire les courses|lista de compras|lista de la compra|9adia|qadia|التسوق|قائمة المشتريات|المشتريات",
  );
  static final _idea = _kw(
    r"idea|ideas|idee|idees|fikra|afkar|فكرة|افكار|what if",
  );
  static final _note = _kw(
    r"note that|note:|take a note|write down|remember that|noter que|note que|prends note|nota que|apunta que|kteb|سجل|ملاحظة|لاحظ ان",
  );

  /// Clause explicitly dictated as a note ("Write down: …") — beats events.
  static final _noteLead = RegExp(
    r"^\s*(?:please\s+)?(?:note that|note:|take a note|write down|jot down|note que|noter que|prends note|nota que|apunta que|ملاحظة)",
    unicode: true,
  );

  /// Hesitation-only clauses ("um, uh, hmm") carry no item.
  static final _onlyFiller = RegExp(
    r'^[\s,.!?…-]*(?:(?:um+|uh+|hm+|erm|euh+|bah|ben|eh+|ah+|oh+|ok|okay|so|well|like|bon|alors|pues|este|ya3ni|yak|اه+|امم+|يعني)[\s,.!?…-]*)+$',
    unicode: true,
  );
  static final _event = _kw(
    r"meeting|meet(?:ing)? with|meet|appointment|appt|interview|conference|call with|dinner with|lunch with|breakfast with|coffee with|date with|party|wedding|flight|class|webinar|reunion|rendez-vous|rendez vous|rdv|entretien|diner avec|dejeuner avec|cafe avec|cours|vol|cita|reunion con|almuerzo con|cena con|standup|stand-up|3ers|l3ers|7afla|maw3id|mow3id|lmaw3id|jtima3|اجتماع|موعد|لقاء|مقابلة|عرس|حفلة|رحلة|عشاء مع|غداء مع",
  );
  static final _taskTrigger = _kw(
    r"i need to|i have to|i must|i should|i've got to|i gotta|need to|have to|must|todo|to do|il faut que je|il faut|je dois|dois|faut que je|tengo que|hay que|debo|khasni|khassni|khasna|lazem|lazm|5asni|يجب ان|يجب علي|يجب|لازم|علي ان|خاصني|خصني",
  );

  static final _priorityHigh = _kw(
    r'urgent|urgently|asap|as soon as possible|important|high priority|top priority|critical|urgente|tres important|prioritaire|darouri|daruri|mohim|ضروري|عاجل|مهم|مستعجل',
  );
  static final _priorityLow = _kw(
    r'low priority|no rush|whenever|when i can|someday|pas urgent|quand je peux|sin prisa|machi darouri|ماشي ضروري|غير مستعجل',
  );

  static final _priorityTail = RegExp(
    r"[,\s]*(?:(?:it'?s|it is|this is|c'est|c est|es|ca)\s+)?(?:very\s+|tres\s+|muy\s+)?(?:urgent|urgente|important|asap|as soon as possible|high priority|top priority|prioritaire|darouri|ضروري|عاجل|مهم|low priority|no rush|pas urgent)[!.\s]*$",
    unicode: true,
  );

  static final _categoryRules = <String, RegExp>{
    'health': _kw(
      r'dentist|doctor|dr|clinic|hospital|pharmacy|medicine|meds|gym|workout|therapy|dentiste|medecin|docteur|pharmacie|medicament|sport|dentista|medico|farmacia|tbib|sbitar|dwa|فارماسي|طبيب|طبيب الاسنان|صيدلية|دواء|مستشفى|رياضة',
    ),
    'finance': _kw(
      r'bill|bills|invoice|pay|rent|bank|tax|taxes|budget|insurance|facture|factures|payer|loyer|banque|impots|assurance|factura|pagar|alquiler|banco|lkera|lfactura|nkhalles|nkhless|khlas|فاتورة|الفاتورة|ادفع|دفع|الكراء|البنك|الضرائب',
    ),
    'work': _kw(
      r'meeting|client|clients|report|boss|office|project|deadline|presentation|email|team|colleague|manager|reunion|travail|bureau|projet|rapport|patron|collegue|trabajo|oficina|proyecto|informe|khedma|lkhedma|اجتماع|العمل|عمل|مشروع|تقرير|المدير|زبون',
    ),
    'home': _kw(
      r'clean|laundry|dishes|vacuum|fix|repair|plumber|garden|trash|menage|lessive|vaisselle|reparer|plombier|limpiar|lavar|arreglar|tsiq|ses9|sse9|نظف|تنظيف|غسيل|اصلاح|الدار|المنزل',
    ),
    'learning': _kw(
      r'study|learn|course|lesson|homework|exam|read|book|revise|etudier|apprendre|cours|lecon|devoirs|examen|lire|livre|estudiar|aprender|curso|leer|libro|n9ra|qraya|ادرس|دراسة|تعلم|امتحان|كتاب|اقرا',
    ),
    'personal': _kw(
      r'mom|mum|dad|mother|father|family|friend|birthday|wife|husband|kids|maman|papa|famille|ami|amie|anniversaire|mama|papa|familia|amigo|cumpleanos|mmi|bba|khti|khouya|3a2ila|ماما|بابا|امي|ابي|العائلة|صديق|عيد ميلاد',
    ),
  };

  // Lead-in phrases stripped from titles (after temporal spans are removed).
  static final _leadIns = RegExp(
    r"^(?:(?:and|also|then|plus|so|oh|um|uh|well|et|aussi|puis|ensuite|alors|donc|y|tambien|ademas|luego|w|o|وايضا|و|ايضا|ثم)\s+)*"
    r"(?:(?:i|je|j'|yo|ana|انا)\s+)?"
    r"(?:also\s+|aussi\s+|tambien\s+|ta\s+)?"
    r"(?:"
    r"remind me(?: to| about| that)?|reminder(?: to)?|don'?t forget(?: to)?|do not forget(?: to)?|"
    r"rappelle[- ]moi(?: de| d'| que)?|n'oublie pas(?: de| d')?|fais-moi penser a|recuerdame(?: que)?|no olvides|"
    r"fakarni(?: b| bach)?|fekkarni(?: b| bach)?|fkarni(?: b| bach)?|ma ?tnsach|ذكرني(?: ب| بان| ان)?|لا تنس(?:ى)?(?: ان)?|"
    r"need to|have to|must|should|'ve got to|gotta|got to|want to|"
    r"il faut que je|il faut|dois|faut que je|veux|tengo que|hay que|debo|quiero|"
    r"khasni|khassni|khasna|lazem|lazm|5asni|bghit|يجب ان|يجب علي|يجب|لازم|علي ان|خاصني|خصني|بغيت|"
    r"have (?:a|an)|have got (?:a|an)|'ve got (?:a|an)|got (?:a|an)|have|ai (?:un|une)|ai|j'ai (?:un|une)|tengo (?:un|una)|tengo|3andi|3ndi|عندي|لدي|"
    r"note that|take a note|write down|remember that|noter que|note que|prends note que|nota que|apunta que|ملاحظة|"
    r"there(?:'s| is) (?:a|an)|il y a (?:un|une)?|hay (?:un|una)?"
    r")?\s*",
    unicode: true,
  );

  static final _ideaLead = RegExp(
    r"^(?:(?:i|je|j'|yo|ana)\s+)?(?:(?:have|got|had|ai|j'ai|tengo|3andi|عندي|لدي)\s+)?(?:(?:a|an|une|un|una)\s+)?(?:new\s+|nouvelle\s+)?(?:idea|idee|fikra|فكرة)\s*(?:for|about|to|:|pour|de|sur|d'|para|sobre|3la|dyal|ل|عن|حول)?\s*",
    unicode: true,
  );

  static final _articles = RegExp(
    r"^(?:a|an|the|some|le|la|les|l'|un|une|des|du|de la|de l'|de|el|los|las|unos|unas|chi|wahed|شي)\s+",
    unicode: true,
  );

  static final _shopLead = RegExp(
    r"^.*?(?<![\p{L}\p{N}])(?:buy|purchase|pick up some|grab some|get some|acheter|achete|j'achete|prendre du|prendre des|comprar|compra|nchri|nechri|nchriw|chri|nechriw|نشري|اشتري|اشتر|شراء|نشتري)(?![\p{L}\p{N}])\s*(?:some\s+)?",
    unicode: true,
  );

  static final _itemSplit = RegExp(
    r"\s*(?:,|\band\b|\bet\b|\by\b|\bw\b|\bo\b|\s+و\s*|\s+و(?=\S)|&|\+)\s*",
    unicode: true,
  );

  static final _sentenceSplit = RegExp(r'[.!?;\n]+');
  static final _connectorSplit = RegExp(
    r"\s*(?:,\s*)?(?<![\p{L}\p{N}])(?:and then|and also|also|then|plus|after that|et puis|puis|ensuite|aussi|apres ca|y luego|luego|ademas|y tambien|o men ba3d|men ba3d|mn b3d|w zid|و بعد ذلك|ثم|وايضا|و ايضا)(?![\p{L}\p{N}])\s*,?\s*",
    unicode: true,
  );
  static final _softSplit = RegExp(
    r"\s*(?:,\s*)?(?<![\p{L}\p{N}])(?:and|et|y|w|و)(?![\p{L}\p{N}])\s+|\s*,\s+|\s+و(?=[\u0621-\u064A]{3})",
    unicode: true,
  );

  // ---- API ----------------------------------------------------------------

  ExtractionResult parse(String rawText, {required tz.TZDateTime now}) {
    final text = TextNormalizer.prepare(rawText);
    if (text.isEmpty) return const ExtractionResult(items: []);
    final language = detectLanguage(text);
    final resolver = TemporalResolver(now);

    final items = <ExtractedItem>[];
    final shoppingItems = <String>[];
    String? shoppingSource;
    String? shoppingDate;

    for (final sentence in _splitSentences(text)) {
      DateTime? carryDate;
      for (final clause in _splitClauses(sentence)) {
        final f = TextNormalizer.fold(clause);
        final temporal = resolver.resolve(clause);
        if (temporal.hasDate && !temporal.dateInferred) {
          carryDate = temporal.date;
        } else if (temporal.hasTime && carryDate != null) {
          temporal.date = carryDate;
          temporal.dateInferred = false;
        }
        final type = _classify(f, temporal);
        if (type == null) continue;

        if (type == ItemType.shoppingList) {
          shoppingItems.addAll(_shoppingItems(clause, f, temporal));
          shoppingSource = shoppingSource == null
              ? clause
              : '$shoppingSource; $clause';
          shoppingDate ??= temporal.dateString;
          continue;
        }

        final title = _title(clause, temporal, type);
        if (title.isEmpty) continue;
        final item = _buildItem(type, title, clause, f, temporal);
        items.add(item);
      }
    }

    if (shoppingItems.isNotEmpty) {
      items.add(
        ExtractedItem(
          type: ItemType.shoppingList,
          title: _shoppingTitle(language),
          date: shoppingDate,
          timezone: timezone,
          category: 'shopping',
          listItems: _dedupe(shoppingItems),
          sourceText: shoppingSource,
        ),
      );
    }

    return ExtractionResult(language: language, summary: null, items: items);
  }

  /// Best-effort language identification for routing and display:
  /// `en`, `fr`, `es`, `ar` (Arabic script) or `ary` (Moroccan Darija).
  static String detectLanguage(String text) {
    final f = TextNormalizer.fold(text);
    final darija = _kw(
      r'khasni|khassni|ghda|m3a|3andi|3ndi|bghit|dyal|lyoum|nchri|fakarni|jem3a|wach|daba|bzaf|chi|had|mn|men|nkhalles|lkhedma|tbib|l3chiya|sba7',
    ).allMatches(f).length;
    if (TextNormalizer.hasArabicScript(text)) {
      final darijaArabic = _kw(
        r'خاصني|خصني|غدا|بغيت|ديال|دابا|بزاف|شي|واش|نشري',
      ).allMatches(text).length;
      return darijaArabic >= 2 ? 'ary' : 'ar';
    }
    if (darija >= 1 &&
            RegExp(r'[a-z][37925][a-z]|^[37925][a-z]|\s[37925][a-z]')
                .hasMatch(f) ||
        darija >= 2) {
      return 'ary';
    }
    final fr = _kw(
      r"je|j'ai|le|la|les|des|du|demain|avec|pour|et|une|un|reunion|acheter|rappelle|aujourd'hui|vendredi|lundi|heures|il faut|dois|faut",
    ).allMatches(f).length;
    final es = _kw(
      r'el|los|las|manana|con|para|comprar|recuerdame|hoy|tengo|que|una|reunion|viernes|lunes|hay',
    ).allMatches(f).length;
    final en = _kw(
      r'the|i|to|and|with|tomorrow|meeting|buy|remind|need|have|on|at|my|for|today',
    ).allMatches(f).length;
    if (fr > en && fr >= es) return 'fr';
    if (es > en && es > fr) return 'es';
    return 'en';
  }

  // ---- internals ------------------------------------------------------------

  Iterable<String> _splitSentences(String text) => text
      .split(_sentenceSplit)
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty);

  List<String> _splitClauses(String sentence) {
    final out = <String>[];
    for (final part in sentence.split(_connectorSplit)) {
      if (part.trim().isEmpty) continue;
      out.addAll(_softSplitClause(part.trim()));
    }
    return out;
  }

  /// Splits on "and"/"et"/"w"/"و"/commas only when the right-hand side
  /// starts a new actionable clause (trigger keyword or date), so that
  /// "buy milk and eggs" stays a single shopping clause.
  List<String> _softSplitClause(String clause) {
    final f = TextNormalizer.fold(clause);
    final matches = _softSplit.allMatches(f).toList();
    if (matches.isEmpty) return [clause];
    final out = <String>[];
    var start = 0;
    for (final m in matches) {
      final leftF = f.substring(start, m.start);
      final rightF = f.substring(m.end);
      final rightHead = rightF.split(_softSplit).first;
      final startsNew =
          _reminder.hasMatch(rightHead) ||
          _taskTrigger.hasMatch(rightHead) ||
          _event.hasMatch(rightHead) ||
          _idea.hasMatch(rightHead) ||
          _note.hasMatch(rightHead) ||
          (_shopping.hasMatch(rightHead) && !_shopping.hasMatch(leftF)) ||
          _startsWithTemporal(rightHead);
      final leftIsShopping =
          _shopping.hasMatch(leftF) &&
          !_reminder.hasMatch(rightHead) &&
          !_event.hasMatch(rightHead) &&
          !_idea.hasMatch(rightHead) &&
          !_taskTrigger.hasMatch(rightHead) &&
          !_startsWithTemporal(rightHead);
      if (startsNew && !leftIsShopping && leftF.trim().isNotEmpty) {
        out.add(clause.substring(start, m.start).trim());
        start = m.end;
      }
    }
    out.add(clause.substring(start).trim());
    return out.where((c) => c.isNotEmpty).toList();
  }

  bool _startsWithTemporal(String f) => RegExp(
    r"^(?:on |le |el |nhar |the )?(?:tomorrow|today|tonight|demain|aujourd'hui|ce soir|ghda|lyoum|غدا|اليوم|manana|hoy|monday|tuesday|wednesday|thursday|friday|saturday|sunday|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|lunes|martes|miercoles|jueves|viernes|sabado|domingo|letnin|tlat|larb3|lkhmis|jem3a|sebt|l7ed|الاثنين|الثلاثاء|الاربعاء|الخميس|الجمعة|السبت|الاحد|next|every|chaque|kol|كل|in \d|dans \d)",
    unicode: true,
  ).hasMatch(f.trim());

  ItemType? _classify(String f, TemporalMatch t) {
    if (_reminder.hasMatch(f)) {
      // "remind me to buy milk" is still a reminder (time-bound alert).
      return ItemType.reminder;
    }
    if (_shopping.hasMatch(f) && !_event.hasMatch(f)) {
      return ItemType.shoppingList;
    }
    if (_shoppingContext.hasMatch(f) && !t.hasTime) {
      return ItemType.shoppingList;
    }
    if (_idea.hasMatch(f)) return ItemType.idea;
    if (_noteLead.hasMatch(f)) return ItemType.note;
    if (_event.hasMatch(f)) return ItemType.event;
    if (_note.hasMatch(f)) return ItemType.note;
    final words = f.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (_onlyFiller.hasMatch(f)) return null;
    if (_taskTrigger.hasMatch(f)) return ItemType.task;
    if (words < 2) return null;
    // A clause that is only a time expression ("at 10") carries no item.
    final stripped = _removeSpans(f, t).trim();
    if (stripped.split(RegExp(r'\s+')).where((w) => w.length > 1).length < 2) {
      return null;
    }
    return ItemType.task;
  }

  String _removeSpans(String s, TemporalMatch t) {
    if (t.spans.isEmpty) return s;
    final spans = [...t.spans]..sort((a, b) => b.$1.compareTo(a.$1));
    var out = s;
    var lastStart = out.length + 1;
    for (final (start, end) in spans) {
      if (end > lastStart) continue; // overlapping; already removed
      out = out.replaceRange(start, end, ' ');
      lastStart = start;
    }
    return out;
  }

  String _title(String clause, TemporalMatch t, ItemType type) {
    var s = _removeSpans(clause, t);
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Strip lead-ins on the folded form, cut the original at the same offset.
    for (var i = 0; i < 3; i++) {
      final f = TextNormalizer.fold(s);
      final m = (type == ItemType.idea ? _ideaLead : _leadIns).firstMatch(f);
      if (m == null || m.end == 0) break;
      s = s.substring(m.end).trim();
    }
    if (type == ItemType.idea || type == ItemType.event) {
      final f = TextNormalizer.fold(s);
      final a = _articles.firstMatch(f);
      if (a != null) s = s.substring(a.end);
    }
    s = s
        .replaceAll(RegExp(r"^[\s,:\-–—'و]+|[\s,:\-–—]+$", unicode: true), '')
        .replaceAll(RegExp(r'\s+(?:at|on|a|le|el|f|3la|for|pour|para)$'), '')
        .trim();
    final pf = TextNormalizer.fold(s);
    final pm = _priorityTail.firstMatch(pf);
    if (pm != null && pm.start > 0) s = s.substring(0, pm.start).trim();
    if (s.length > 140) s = '${s.substring(0, 137).trimRight()}…';
    return TextNormalizer.capitalize(s);
  }

  Iterable<String> _shoppingItems(String clause, String f, TemporalMatch t) {
    var s = _removeSpans(clause, t);
    final lead = _shopLead.firstMatch(TextNormalizer.fold(s));
    if (lead != null) {
      s = s.substring(lead.end);
    } else {
      final ctx = _shoppingContext.firstMatch(TextNormalizer.fold(s));
      if (ctx != null) s = s.substring(ctx.end);
    }
    s = s.replaceFirst(RegExp(r'^\s*(?::|for|pour|para)\s*'), '');
    final folded = TextNormalizer.fold(s);
    // Split on folded text (same length) and cut original.
    final out = <String>[];
    var start = 0;
    for (final m in _itemSplit.allMatches(folded)) {
      out.add(s.substring(start, m.start));
      start = m.end;
    }
    out.add(s.substring(start));
    return out
        .map((e) {
          var x = e.trim();
          final a = _articles.firstMatch(TextNormalizer.fold(x));
          if (a != null) x = x.substring(a.end);
          x = x.replaceAll(
            RegExp(r'^\s*(?:at the|from the|au|a la|chez)\s+.*$'),
            '',
          );
          x = x.replaceAll(RegExp(r'[\s,.;:]+$'), '');
          return TextNormalizer.capitalize(x);
        })
        .where((e) => e.isNotEmpty && e.length <= 80);
  }

  ExtractedItem _buildItem(
    ItemType type,
    String title,
    String clause,
    String f,
    TemporalMatch t,
  ) {
    var priority = ItemPriority.none;
    if (_priorityHigh.hasMatch(f)) priority = ItemPriority.high;
    if (_priorityLow.hasMatch(f)) priority = ItemPriority.low;

    String? category;
    for (final e in _categoryRules.entries) {
      if (e.value.hasMatch(f)) {
        category = e.key;
        break;
      }
    }

    var needsClarification = t.ambiguous;
    String? question = t.ambiguous
        ? 'Which day exactly? (${t.ambiguityReason})'
        : null;
    if (type == ItemType.event && !t.hasDate && !t.hasTime) {
      needsClarification = true;
      question = 'When is this?';
    }
    if (type == ItemType.reminder && !t.hasDate && !t.hasTime) {
      needsClarification = true;
      question = 'When should I remind you?';
    }

    final people = _people(clause);
    final isTimed =
        type == ItemType.event ||
        type == ItemType.reminder ||
        type == ItemType.task;

    return ExtractedItem(
      type: type,
      title: title,
      date: isTimed ? t.dateString : null,
      time: isTimed ? t.timeString : null,
      timezone: timezone,
      priority: priority,
      category: category,
      recurrence: t.recurrence,
      people: people,
      requiresClarification: needsClarification,
      clarificationQuestion: question,
      sourceText: clause,
    );
  }

  static final _withPerson = RegExp(
    r"(?<![\p{L}])(?:with|avec|con|m3a|mea|مع)\s+((?:dr\.?\s+|mr\.?\s+|mrs\.?\s+|ms\.?\s+)?\p{Lu}[\p{L}'\-]+(?:\s+\p{Lu}[\p{L}'\-]+)?)",
    unicode: true,
  );
  static final _arabicPerson = RegExp(r'مع\s+([ء-ي]{2,})', unicode: true);

  List<String> _people(String clause) {
    final out = <String>{};
    for (final m in _withPerson.allMatches(clause)) {
      out.add(m.group(1)!.trim());
    }
    for (final m in _arabicPerson.allMatches(clause)) {
      out.add(m.group(1)!.trim());
    }
    return out.toList();
  }

  String _shoppingTitle(String language) => switch (language) {
    'fr' => 'Liste de courses',
    'es' => 'Lista de compras',
    'ar' ||
    'ary' when TextNormalizer.hasArabicScript(language) => 'قائمة التسوق',
    'ar' => 'قائمة التسوق',
    _ => 'Shopping list',
  };

  List<String> _dedupe(List<String> items) {
    final seen = <String>{};
    return [
      for (final i in items)
        if (seen.add(TextNormalizer.fold(i))) i,
    ];
  }
}
