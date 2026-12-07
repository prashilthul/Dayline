import 'package:flutter_test/flutter_test.dart';
import 'package:dayline/data/settings.dart';

void main() {
  test('system, light and dark are the only schemes', () {
    expect(SchemeChoice.values, hasLength(3));
  });

  test('the reminder window can be copied without mutating the source', () {
    const plan = ReminderPlan();
    final next = plan.copyWith(perDay: 1, startHour: 20);
    expect(next.perDay, 1);
    expect(next.startHour, 20);
    expect(plan.perDay, 3);
  });
}