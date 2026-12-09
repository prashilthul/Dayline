import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:dayline/data/quotes_api.dart';
import 'package:dayline/data/settings.dart';
import 'package:dayline/data/quote.dart';

void main() {
  test('asks for a random quote the way a free key is allowed to', () async {
    late Uri asked;
    final api = QuotesApi(
      client: MockClient((request) async {
        asked = request.url;
        return http.Response(jsonEncode([{'quote': 'Stay.', 'author': 'Someone'}]), 200);
      }),
    );
    final quote = await api.random(key: 'k', topic: 'wisdom');
    expect(quote.text, 'Stay.');
    expect(asked.queryParameters, {'categories': 'wisdom'});
    await api.random(key: 'k');
    expect(asked.hasQuery, isFalse);
  });

  group('parseQuotes', () {
    test('reads the bare list shape', () {
      final quotes = parseQuotes(jsonEncode([
        {'quote': 'The unexamined life is not worth living.', 'author': 'Socrates'},
      ]));
      expect(quotes, hasLength(1));
      expect(quotes.first.author, 'Socrates');
      expect(quotes.first.topic, isNull);
    });

    test('reads the wrapped shape with work and categories', () {
      final quotes = parseQuotes(jsonEncode({
        'quotes': [
          {
            'quote': 'You have power over your mind.',
            'author': 'Marcus Aurelius',
            'work': 'Meditations',
            'categories': ['philosophy'],
          },
        ],
      }));
      expect(quotes.single.source, 'Meditations');
    });

    test('drops entries without text or author', () {
      final quotes = parseQuotes(jsonEncode([
        {'quote': 'kept', 'author': 'someone'},
      ]));
      expect(quotes, hasLength(1));
      expect(parseQuotes('[]'), isEmpty);
      expect(parseQuotes(jsonEncode([{'quote': '', 'author': 'x'}])), isEmpty);
    });

    test('rejects anything that is not json', () {
      expect(() => parseQuotes('<html>502</html>'), throwsA(isA<ApiException>()));
    });
  });

  group('Quote identity', () {
    test('same text and author land on the same id', () {
      const a = Quote(text: 'Stay.', author: 'Someone');
      const b = Quote(text: '  stay. ', author: 'SOMEONE', source: 'A Book');
      expect(a.id, b.id);
    });

    test('different authors never collide', () {
      const a = Quote(text: 'Stay.', author: 'One');
      const b = Quote(text: 'Stay.', author: 'Two');
      expect(a.id, isNot(b.id));
    });

    test('survives a json round trip', () {
      const quote = Quote(text: 'Stay.', author: 'Someone', source: 'Book', topic: 'life');
      final restored = Quote.fromJson(jsonDecode(jsonEncode(quote.toJson())));
      expect(restored, quote);
      expect(restored!.source, 'Book');
    });
  });

  group('ReminderPlan', () {
    test('keeps the window inside the day and open', () {
      const plan = ReminderPlan(startHour: 8, endHour: 22);
      expect(plan.copyWith(startHour: -3).startHour, 0);
      expect(plan.copyWith(endHour: 30).endHour, 24);
      final pushed = plan.copyWith(startHour: 22);
      expect((pushed.startHour, pushed.endHour), (22, 23));
      final pulled = plan.copyWith(endHour: 8);
      expect((pulled.startHour, pulled.endHour), (7, 8));
      expect(plan.copyWith(enabled: false).timesFor(DateTime(2026, 3, 14)), isEmpty);
    });

    test('rolls the same times for the same day', () {
      const plan = ReminderPlan();
      final day = DateTime(2026, 3, 14);
      expect(plan.timesFor(day), plan.timesFor(day));
    });

    test('rolls a different order of times for a different day', () {
      const plan = ReminderPlan();
      final a = plan.timesFor(DateTime(2026, 3, 14));
      final b = plan.timesFor(DateTime(2026, 3, 15));
      expect(a.map((t) => t.minute), isNot(b.map((t) => t.minute)));
    });

    test('returns the requested count, inside the window, in order', () {
      const plan = ReminderPlan(perDay: 3, startHour: 8, endHour: 22);
      for (var day = 1; day <= 28; day++) {
        final times = plan.timesFor(DateTime(2026, 2, day));
        expect(times, hasLength(3));
        expect(times.map((t) => t.hour).every((h) => h >= 8 && h < 22), isTrue);
        expect(List.of(times)..sort(), times);
      }
    });

    test('clamps a corrupt plan instead of crashing', () {
      final plan = ReminderPlan.fromJson({'perDay': 99, 'startHour': -4, 'endHour': 900});
      expect(plan.perDay, ReminderPlan.maxPerDay);
      expect(plan.startHour, 0);
      expect(plan.endHour, 24);
    });

    test('off keeps the chosen cadence for when it comes back', () {
      const plan = ReminderPlan(perDay: 5);
      final off = plan.copyWith(enabled: false);
      expect(off.perDay, 5);
      expect(off.timesFor(DateTime(2026, 3, 14)), isEmpty);

      final back = ReminderPlan.fromJson(off.toJson());
      expect(back.enabled, isFalse);
      expect(back.perDay, 5);
    });

    test('a plan written before the flag existed still reads', () {
      final old = ReminderPlan.fromJson({'perDay': 0, 'startHour': 8, 'endHour': 22});
      expect(old.enabled, isFalse);
      expect(old.perDay, ReminderPlan.minPerDay);
      expect(ReminderPlan.fromJson({'perDay': 2}).enabled, isTrue);
    });
  });

  group('DaylineSettings', () {
    test('round trips through json', () {
      const settings = DaylineSettings(scheme: SchemeChoice.dark, topics: {'truth', 'time'});
      final restored = DaylineSettings.decode(settings.encode());
      expect(restored.scheme, SchemeChoice.dark);
      expect(restored.topics, {'truth', 'time'});
    });

    test('never asks for more reminders than allowed', () {
      const settings = DaylineSettings(reminders: ReminderPlan(perDay: 100));
      expect(DaylineSettings.decode(settings.encode()).reminders.perDay, ReminderPlan.maxPerDay);
    });

    test('a corrupt blob falls back to defaults', () {
      expect(DaylineSettings.decode('{not json').scheme, SchemeChoice.system);
      expect(DaylineSettings.decode(null).topics, isNotEmpty);
    });
  });
}