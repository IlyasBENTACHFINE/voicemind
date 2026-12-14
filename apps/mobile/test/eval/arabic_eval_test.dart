// Arabic / Moroccan Darija / code-switched extraction evaluation for the
// on-device LocalRuleParser (rules, not AI).
//
// Dataset: supabase/tests/eval/arabic_extraction_cases.json — 200 cases
// (70 MSA, 80 Darija, 30 Arabic-French, 20 Arabic-English) whose ground
// truth is the CORRECT interpretation, written by hand and never adjusted to
// the parser's output. Unlike extraction_eval_test.dart, extra items count
// as errors (a shopping list split into tasks fails).
//
// Each case is its own test. Cases the parser does not handle yet are listed
// in [kKnownLimitations] and reported as skipped with the reason, so they
// stay visible instead of being dropped. The aggregate metrics (intent
// precision/recall, date, time, recurrence, title and shopping-item
// accuracy, per language) are written to build/arabic_eval_report.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/features/ai_processing/data/local_rule_parser.dart';
import 'package:voicemind/features/ai_processing/domain/extraction_models.dart';
import 'package:voicemind/features/ai_processing/domain/text_normalizer.dart';

/// Regression floor for the share of fully-correct cases. Raise it as the
/// parser improves; never lower it to make a change pass.
const kMinArabicCasePassRate = 0.97;

/// Cases that the rule parser is known to get wrong, with the reason. They
/// are still scored in the report.
const kKnownLimitations = <String, String>{
  'ary-064':
      '«غدا» is both "tomorrow" and, as transcribed without hamza, «غداء» '
      '(lunch); the second «غدا مع صاحبي» is read as a task, not a lunch '
      'event',
  'ar-fr-013':
      '"anniversaire" (birthday) is not an event keyword: adding it would '
      'turn "acheter un cadeau d\'anniversaire" into an event',
};

String _fold(String s) => TextNormalizer.fold(TextNormalizer.prepare(s));

String _typeName(ItemType t) =>
    t == ItemType.shoppingList ? 'shopping_list' : t.name;

class _Score {
  int cases = 0, passed = 0;
  int expected = 0, produced = 0, typeMatched = 0;
  final fields = <String, List<int>>{}; // name → [ok, total]
  int shopExpected = 0, shopFound = 0, shopCountOk = 0, shopCountTotal = 0;

  void field(String name, bool ok) {
    final f = fields.putIfAbsent(name, () => [0, 0]);
    if (ok) f[0]++;
    f[1]++;
  }

  double _r(int a, int b) =>
      b == 0 ? 1 : double.parse((a / b).toStringAsFixed(3));

  Map<String, Object> toJson() => {
    'cases': cases,
    'fully_correct': passed,
    'case_pass_rate': _r(passed, cases),
    'intent_recall': _r(typeMatched, expected),
    'intent_precision': _r(typeMatched, produced),
    for (final e in fields.entries)
      '${e.key}_accuracy':
          '${_r(e.value[0], e.value[1])} '
          '(${e.value[0]}/${e.value[1]})',
    'shopping_item_recall':
        '${_r(shopFound, shopExpected)} '
        '($shopFound/$shopExpected)',
    'shopping_item_count_exact':
        '${_r(shopCountOk, shopCountTotal)} '
        '($shopCountOk/$shopCountTotal)',
  };
}

/// Failed checks of [actual] against [exp]; records field-level stats.
List<String> _check(
  Map<String, dynamic> exp,
  ExtractedItem actual, [
  _Score? s,
]) {
  final fails = <String>[];
  void rec(String f, bool ok) {
    s?.field(f, ok);
    if (!ok) fails.add(f);
  }

  if (exp['title_any'] case final List<dynamic> any) {
    final hay = _fold('${actual.title} ${actual.listItems.join(' ')}');
    rec('title', any.any((k) => hay.contains(_fold(k as String))));
  }
  if (exp['title_exact'] case final String t) {
    rec('title', actual.title == t);
  }
  for (final f in ['date', 'time', 'recurrence']) {
    if (!exp.containsKey(f)) continue;
    final got = switch (f) {
      'date' => actual.date,
      'time' => actual.time,
      _ => actual.recurrence,
    };
    rec(f, got == exp[f]);
  }
  if (exp['items_include'] case final List<dynamic> inc) {
    final got = actual.listItems.map(_fold).toList();
    var found = 0;
    for (final i in inc) {
      if (got.any((g) => g.contains(_fold(i as String)))) found++;
    }
    if (s != null) {
      s.shopExpected += inc.length;
      s.shopFound += found;
    }
    if (found < inc.length) fails.add('items');
  }
  if (exp['items_count'] case final int n) {
    final ok = actual.listItems.length == n;
    if (s != null) {
      s.shopCountTotal++;
      if (ok) s.shopCountOk++;
    }
    if (!ok) fails.add('items_count');
  }
  if (exp['requires_clarification'] case final bool c) {
    rec('clarification', actual.requiresClarification == c);
  }
  return fails;
}

/// Scores one case; returns the problems (empty = fully correct).
List<String> _score(
  Map<String, dynamic> c,
  ExtractionResult r,
  _Score total,
  _Score lang,
) {
  final expected = (c['expected'] as List).cast<Map<String, dynamic>>();
  final pool = [...r.items];
  final problems = <String>[];
  for (final s in [total, lang]) {
    s.cases++;
    s.expected += expected.length;
    s.produced += r.items.length;
  }
  for (final e in expected) {
    final sameType = pool.where((a) => _typeName(a.type) == e['type']).toList();
    if (sameType.isEmpty) {
      problems.add('missing ${e['type']}');
      continue;
    }
    sameType.sort((a, b) => _check(e, a).length - _check(e, b).length);
    final best = sameType.first;
    pool.remove(best);
    total.typeMatched++;
    lang.typeMatched++;
    _check(e, best, lang);
    final fails = _check(e, best, total);
    if (fails.isNotEmpty) {
      problems.add(
        '${e['type']} "${best.title}": wrong ${fails.join(',')} '
        '(date=${best.date} time=${best.time} rec=${best.recurrence} '
        'items=${best.listItems})',
      );
    }
  }
  for (final extra in pool) {
    problems.add('extra ${_typeName(extra.type)} "${extra.title}"');
  }
  if (problems.isEmpty) {
    total.passed++;
    lang.passed++;
  }
  return problems;
}

void main() {
  tzdata.initializeTimeZones();
  final file = File('../../supabase/tests/eval/arabic_extraction_cases.json');
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final ref = data['reference'] as Map<String, dynamic>;
  final zone = ref['timezone'] as String;
  final refNow = DateTime.parse(ref['now'] as String);
  final now = tz.TZDateTime(
    tz.getLocation(zone),
    refNow.year,
    refNow.month,
    refNow.day,
    refNow.hour,
    refNow.minute,
  );
  final parser = LocalRuleParser(timezone: zone);
  final cases = (data['cases'] as List).cast<Map<String, dynamic>>();

  test('dataset has the required coverage', () {
    final by = <String, int>{};
    for (final c in cases) {
      by.update(c['lang'] as String, (v) => v + 1, ifAbsent: () => 1);
    }
    expect(by['ar'], greaterThanOrEqualTo(70));
    expect(by['ary'], greaterThanOrEqualTo(80));
    expect(by['ar-fr'], greaterThanOrEqualTo(30));
    expect(by['ar-en'], greaterThanOrEqualTo(20));
    expect(cases.map((c) => c['id']).toSet().length, cases.length);
  });

  group('Arabic case', () {
    for (final c in cases) {
      final id = c['id'] as String;
      final known = kKnownLimitations[id];
      test('$id ${c['input']}', () {
        final r = parser.parse(c['input'] as String, now: now);
        final problems = _score(c, r, _Score(), _Score());
        expect(problems, isEmpty, reason: problems.join('; '));
      }, skip: known == null ? false : 'known limitation: $known');
    }
  });

  test('held-out set (written after the rules were frozen): report only', () {
    final held = jsonDecode(
      File('../../supabase/tests/eval/arabic_heldout_cases.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final total = _Score();
    final byLang = <String, _Score>{};
    final failures = <Map<String, Object?>>[];
    for (final c in (held['cases'] as List).cast<Map<String, dynamic>>()) {
      final r = parser.parse(c['input'] as String, now: now);
      final lang = byLang.putIfAbsent(c['lang'] as String, _Score.new);
      final problems = _score(c, r, total, lang);
      if (problems.isNotEmpty) {
        failures.add({
          'id': c['id'],
          'input': c['input'],
          'problems': problems,
        });
      }
    }
    final report = {
      'note': 'Held-out: never used to tune the parser.',
      'total': total.toJson(),
      'by_language': {for (final e in byLang.entries) e.key: e.value.toJson()},
      'failures': failures,
    };
    Directory('build').createSync(recursive: true);
    File('build/arabic_heldout_report.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    // ignore: avoid_print
    print('ARABIC_HELDOUT ${jsonEncode({...report}..remove('failures'))}');
    expect(total.cases, 40);
  });

  test('aggregate report (all cases, including known limitations)', () {
    final total = _Score();
    final byLang = <String, _Score>{};
    final failures = <Map<String, Object?>>[];
    final sw = Stopwatch()..start();
    for (final c in cases) {
      final r = parser.parse(c['input'] as String, now: now);
      final lang = byLang.putIfAbsent(c['lang'] as String, _Score.new);
      final problems = _score(c, r, total, lang);
      if (problems.isNotEmpty) {
        failures.add({
          'id': c['id'],
          'input': c['input'],
          'known_limitation': kKnownLimitations[c['id']],
          'problems': problems,
        });
      }
    }
    sw.stop();
    final report = {
      'parser': 'LocalRuleParser (on-device rules, not AI)',
      'dataset': 'supabase/tests/eval/arabic_extraction_cases.json',
      'total': total.toJson(),
      'parse_ms_per_case': double.parse(
        (sw.elapsedMicroseconds / 1000 / cases.length).toStringAsFixed(3),
      ),
      'by_language': {for (final e in byLang.entries) e.key: e.value.toJson()},
      'failures': failures,
    };
    Directory('build').createSync(recursive: true);
    File('build/arabic_eval_report.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    // ignore: avoid_print
    print('ARABIC_EVAL ${jsonEncode({...report}..remove('failures'))}');
    expect(
      total.passed / total.cases,
      greaterThanOrEqualTo(kMinArabicCasePassRate),
    );
  });
}
