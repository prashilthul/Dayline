import 'package:flutter_test/flutter_test.dart';
import 'package:dayline/data/settings.dart';
import 'package:dayline/features/notifications/reminder_service.dart';

void main() {
  test('a window opened at midnight fills the whole horizon', () {
    const plan = ReminderPlan();
    final from = DateTime(2026, 3, 2);
    final times = ReminderService.windowFor(plan, from);

    expect(times, hasLength(plan.perDay * ReminderService.horizonDays));
    expect(times.first.isAfter(from), isTrue);
    for (var i = 1; i < times.length; i++) {
      expect(times[i].isAfter(times[i - 1]), isTrue);
    }
  });

  test('the horizon reaches two weeks ahead, not five days', () {
    const plan = ReminderPlan();
    final from = DateTime(2026, 3, 2);
    final times = ReminderService.windowFor(plan, from);

    expect(times.last.difference(from).inDays, ReminderService.horizonDays - 1);
  });

  test('an evening open still schedules the next morning', () {
    const plan = ReminderPlan();
    final from = DateTime(2026, 3, 2, 22, 30);
    final times = ReminderService.windowFor(plan, from);

    expect(times, isNotEmpty);
    final first = times.first;
    expect(first.isAfter(DateTime(2026, 3, 3)), isTrue);
  });

  test('a quiet plan schedules nothing', () {
    const plan = ReminderPlan(enabled: false);
    expect(ReminderService.windowFor(plan, DateTime(2026, 3, 2)), isEmpty);
  });
}
