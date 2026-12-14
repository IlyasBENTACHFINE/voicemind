import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/features/ai_processing/domain/temporal_resolver.dart';
import 'package:voicemind/features/ai_processing/domain/text_normalizer.dart';

import '../helpers/test_env.dart';

void main() {
  late TemporalResolver r;
  setUp(() => r = TemporalResolver(refNow()));

  TemporalMatch res(String s) => r.resolve(TextNormalizer.prepare(s));
  String? d(String s) => res(s).dateString;
  String? t(String s) {
    final m = res(s);
    return m.hasTime
        ? '${m.hour.toString().padLeft(2, '0')}:${m.minute.toString().padLeft(2, '0')}'
        : null;
  }

  group('relative days', () {
    test('tomorrow in 5 languages', () {
      for (final s in ['tomorrow', 'demain', 'mañana', 'ghda', 'غدا']) {
        expect(d(s), '2026-12-15', reason: s);
      }
    });
    test('day after tomorrow', () {
      for (final s in [
        'the day after tomorrow',
        'après-demain',
        'pasado mañana',
        "ba3d ghda",
      ]) {
        expect(d(s), '2026-12-16', reason: s);
      }
    });
    test('today / tonight', () {
      expect(d("aujourd'hui"), '2026-12-14');
      expect(t('tonight'), '19:00');
    });
  });

  group('weekdays', () {
    test('Friday → next Friday', () {
      for (final s in [
        'on Friday',
        'vendredi',
        'viernes',
        'nhar jem3a',
        'يوم الجمعة',
      ]) {
        expect(d(s), '2026-12-18', reason: s);
      }
    });
    test('same weekday means next week, not today', () {
      expect(d('Monday'), '2026-12-21');
    });
  });

  group('times', () {
    test('formats', () {
      expect(t('at 10 AM'), '10:00');
      expect(t('à 14h30'), '14:30');
      expect(t('a las 9 de la noche'), '21:00');
      expect(t('at 3'), '15:00', reason: 'bare 1-6 assumed afternoon');
      expect(t('at noon'), '12:00');
      expect(t('f 10'), '10:00', reason: 'Darija connector at end');
      expect(t('الساعة العاشرة صباحا'), '10:00');
    });
    test('numbers that are not times are ignored', () {
      expect(t('buy 2 eggs'), isNull);
      expect(t('f 2 jours'), isNull);
    });
    test('invalid hour rejected', () => expect(t('at 25:00'), isNull));
  });

  group('relative offsets', () {
    test('in two hours', () {
      expect(d('in two hours'), '2026-12-14');
      expect(t('in two hours'), '11:30');
      expect(t('dans 30 minutes'), '10:00');
    });
    test('crosses midnight', () {
      final late = TemporalResolver(
        tz.TZDateTime(tz.getLocation(kZone), 2026, 12, 14, 23, 30),
      );
      final m = late.resolve('in 2 hours');
      expect(m.dateString, '2026-12-15');
      expect(m.hour, 1);
    });
  });

  group('explicit dates', () {
    test('day-first and named months', () {
      expect(d('le 24 décembre'), '2026-12-24');
      expect(
        d('on January 5th'),
        '2027-01-05',
        reason: 'past month rolls to next year',
      );
      expect(d('15/01'), '2027-01-15');
      expect(d('12/28'), '2026-12-28', reason: 'US order when unambiguous');
    });
    test('ambiguous day/month flagged', () {
      final m = res('05/06');
      expect(m.ambiguous, isTrue);
    });
    test('impossible dates rejected', () => expect(d('February 30'), isNull));
  });

  group('periods and recurrence', () {
    test('end of week / month', () {
      expect(d('by the end of the week'), '2026-12-18');
      expect(d('avant la fin du mois'), '2026-12-31');
    });
    test('next month is ambiguous, never invented', () {
      final m = res('next month');
      expect(m.ambiguous, isTrue);
    });
    test('recurrences', () {
      expect(res('every day').recurrence, 'daily');
      expect(res('tous les lundis').recurrence, 'weekly');
      expect(res('كل يوم جمعة').recurrence, 'weekly');
      expect(res('kol chher').recurrence, 'monthly');
    });
  });

  test('bare time infers today if ahead, else tomorrow', () {
    final m = res('at 4');
    expect(m.dateString, '2026-12-14');
    expect(m.dateInferred, isTrue);
    expect(res('at 8 am').dateString, '2026-12-15');
  });

  test('DST-safe: New York spring-forward day still resolves', () {
    final ny = tz.TZDateTime(
      tz.getLocation('America/New_York'),
      2027,
      3,
      13,
      12,
    );
    final m = TemporalResolver(ny).resolve('tomorrow at 2:30 am');
    expect(m.dateString, '2027-03-14');
    expect(m.hour, 2);
  });
}
