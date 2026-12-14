import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/features/ai_processing/data/local_rule_parser.dart';
import 'package:voicemind/features/ai_processing/domain/extraction_models.dart';
import 'package:voicemind/features/ai_processing/domain/text_normalizer.dart';
import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';

import '../helpers/test_env.dart';

/// Transcripts as Whisper actually writes them (punctuated "p.m.", digits,
/// "by" for "buy"), fed through the speech cleanup and the offline parser.
void main() {
  initTz();
  final now = tz.TZDateTime(tz.UTC, 2026, 12, 14, 9);
  ExtractionResult parse(String whisper) => LocalRuleParser(timezone: 'UTC')
      .parse(OfflineTranscriptionService.cleanTranscript(whisper), now: now);

  test('"p.m." is not a sentence break', () {
    expect(
      TextNormalizer.prepare('call at 5 p.m. tomorrow'),
      'call at 5 pm tomorrow',
    );
    expect(
      TextNormalizer.prepare('call at 5 p.m. Buy milk'),
      'call at 5 pm. Buy milk',
    );
    expect(TextNormalizer.prepare('Meeting at 9 a.m.'), 'Meeting at 9 am.');
  });

  test(
    'Whisper tiny output (real, from the native test) → reminder + list',
    () {
      final r = parse(
        'remind me to call Sarah tomorrow at 5 p.m. by Milk, Exyn Bread.',
      );
      final reminder = r.items.firstWhere((i) => i.type == ItemType.reminder);
      expect(reminder.title, 'Call Sarah');
      expect(reminder.date, '2026-12-15');
      expect(reminder.time, '17:00');
      final list = r.items.firstWhere((i) => i.type == ItemType.shoppingList);
      expect(list.listItems, contains('Milk'));
    },
  );

  test('Whisper base output → reminder + 3 groceries', () {
    final r = parse(
      'Remind me to call Sarah tomorrow at 5 p.m. by milk, eggs and bread.',
    );
    final list = r.items.firstWhere((i) => i.type == ItemType.shoppingList);
    expect(list.listItems, containsAll(['Milk', 'Eggs', 'Bread']));
  });

  test('a.m. inside a sentence keeps the time', () {
    final r = parse(
      'I have a dentist appointment on Friday at 10.30 in the morning.',
    );
    expect(r.items, isNotEmpty);
    final r2 = parse('Meeting with the team at 9 a.m. tomorrow.');
    final e = r2.items.first;
    expect(e.time, '09:00');
    expect(e.date, '2026-12-15');
  });
}
