import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/features/ai_processing/data/local_rule_parser.dart';

void main() {
  test('probe', () {
    tzdata.initializeTimeZones();
    final loc = tz.getLocation('Africa/Casablanca');
    final now = tz.TZDateTime(loc, 2026, 12, 14, 9, 30); // Monday
    final p = LocalRuleParser(timezone: 'Africa/Casablanca');
    for (final s in [
      "Tomorrow I have a meeting with Sarah at 10 AM. Remind me to call my dentist on Friday. I also need to buy milk and eggs. I have an idea for a new mobile application.",
      "Demain 3andi réunion m3a Ahmed à 10 heures, et vendredi khasni nkhalles la facture.",
      "Rappelle-moi d'appeler maman ce soir et acheter du pain, des tomates et du fromage",
      "غدا عندي اجتماع مع أحمد الساعة 3 مساء وذكرني أن أدفع الفاتورة يوم الجمعة",
      "Every Friday call grandma. In two hours send the report to the client, it's urgent",
      "Mañana tengo una cita con el médico a las 9 y tengo que comprar leche",
    ]) {
      final r = p.parse(s, now: now);
      // ignore: avoid_print
      print('${r.language}: ${const JsonEncoder.withIndent(' ').convert(r.items.map((e) => {'t': e.type.name, 'title': e.title, 'd': e.date, 'h': e.time, 'rec': e.recurrence, 'cat': e.category, 'pri': e.priority.name, 'items': e.listItems, 'clar': e.requiresClarification}).toList())}');
    }
  });
}
