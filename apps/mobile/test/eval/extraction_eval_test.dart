// Multilingual extraction evaluation for the on-device LocalRuleParser.
//
// Dataset: supabase/tests/eval/extraction_cases.json (shared with the
// server-side eval of the cloud LLM pipeline). The ground truth describes the
// CORRECT interpretation, not what the heuristic parser happens to produce, so
// the score here is an honest measure of the offline fallback. The test fails
// only if accuracy regresses below [kMinCasePassRate]; the full report is
// written to build/eval_report.json.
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
const kMinCasePassRate = 0.85;

String _fold(String s) => TextNormalizer.fold(TextNormalizer.prepare(s));

String _typeName(ItemType t) =>
    t == ItemType.shoppingList ? 'shopping_list' : t.name;

/// Returns the list of failed checks for [actual] against [exp] (empty = ok).
List<String> _check(Map<String, dynamic> exp, ExtractedItem actual) {
  final fails = <String>[];
  if (exp['title_any'] case final List<dynamic> any) {
    final hay = _fold('${actual.title} ${actual.listItems.join(' ')}');
    if (!any.any((k) => hay.contains(_fold(k as String)))) fails.add('title');
  }
  for (final f in ['date', 'time', 'recurrence']) {
    if (!exp.containsKey(f)) continue;
    final got = switch (f) {
      'date' => actual.date,
      'time' => actual.time,
      _ => actual.recurrence,
    };
    if (got != exp[f]) fails.add(f);
  }
  if (exp['items_include'] case final List<dynamic> inc) {
    final got = actual.listItems.map(_fold).join(' | ');
    if (!inc.every((i) => got.contains(_fold(i as String)))) fails.add('items');
  }
  if (exp['requires_clarification'] case final bool c) {
    if (actual.requiresClarification != c) fails.add('clarification');
  }
  return fails;
}

void main() {
  test('multilingual extraction eval (LocalRuleParser)', () {
    tzdata.initializeTimeZones();
    final file = File('../../supabase/tests/eval/extraction_cases.json');
    expect(file.existsSync(), isTrue, reason: 'dataset missing');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final ref = data['reference'] as Map<String, dynamic>;
    final zone = ref['timezone'] as String;
    final loc = tz.getLocation(zone);
    final refNow = DateTime.parse(ref['now'] as String);
    final now = tz.TZDateTime(
      loc,
      refNow.year,
      refNow.month,
      refNow.day,
      refNow.hour,
      refNow.minute,
    );
    final parser = LocalRuleParser(timezone: zone);

    final cases = (data['cases'] as List).cast<Map<String, dynamic>>();
    expect(cases.length, greaterThanOrEqualTo(100));

    var passed = 0, expTotal = 0, typeOk = 0, fieldChecks = 0, fieldOk = 0;
    final byLang = <String, List<int>>{};
    final failures = <Map<String, dynamic>>[];

    for (final c in cases) {
      final r = parser.parse(c['input'] as String, now: now);
      final expected = (c['expected'] as List).cast<Map<String, dynamic>>();
      final pool = [...r.items];
      final problems = <String>[];
      if (expected.isEmpty && r.items.isNotEmpty) {
        problems.add('expected no items, got ${r.items.length}');
      }
      for (final e in expected) {
        expTotal++;
        final sameType = pool
            .where((a) => _typeName(a.type) == e['type'])
            .toList();
        if (sameType.isEmpty) {
          problems.add('missing ${e['type']}');
          continue;
        }
        typeOk++;
        // Choose the candidate with the fewest failed checks.
        sameType.sort((a, b) => _check(e, a).length - _check(e, b).length);
        final best = sameType.first;
        pool.remove(best);
        final fails = _check(e, best);
        final checks = e.keys.where((k) => k != 'type').length;
        fieldChecks += checks;
        fieldOk += checks - fails.length;
        if (fails.isNotEmpty) {
          problems.add(
            '${e['type']} "${best.title}": wrong ${fails.join(',')}'
            ' (date=${best.date} time=${best.time} rec=${best.recurrence})',
          );
        }
      }
      final ok = problems.isEmpty;
      if (ok) passed++;
      (byLang[c['lang'] as String] ??= [0, 0])
        ..[0] += ok ? 1 : 0
        ..[1] += 1;
      if (!ok) {
        failures.add({
          'id': c['id'],
          'input': c['input'],
          'problems': problems,
        });
      }
    }

    final rate = passed / cases.length;
    final report = {
      'parser': 'LocalRuleParser (on-device rules, not AI)',
      'cases': cases.length,
      'fully_correct': passed,
      'case_pass_rate': double.parse(rate.toStringAsFixed(3)),
      'expected_items': expTotal,
      'item_type_recall': double.parse((typeOk / expTotal).toStringAsFixed(3)),
      'field_accuracy_on_matched': double.parse(
        (fieldOk / fieldChecks).toStringAsFixed(3),
      ),
      'by_language': {
        for (final e in byLang.entries) e.key: '${e.value[0]}/${e.value[1]}',
      },
      'failures': failures,
    };
    Directory('build').createSync(recursive: true);
    File('build/eval_report.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    // ignore: avoid_print
    print('EVAL ${jsonEncode({...report}..remove('failures'))}');
    expect(rate, greaterThanOrEqualTo(kMinCasePassRate));
  });
}
