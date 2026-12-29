import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/countdown_event.dart';

void main() {
  test('computes calendar-day countdown and text', () {
    final event = CountdownEvent.create(
      title: '  期末考  ',
      targetDate: '2027-01-01',
      targetTime: '09:30',
    );
    expect(event.title, '期末考');
    expect(event.daysUntil(DateTime(2026, 12, 29)), 3);
    expect(event.countdownText(DateTime(2026, 12, 29)), '3');
    expect(event.countdownText(DateTime(2027, 1, 1)), '今天');
    expect(event.countdownText(DateTime(2027, 1, 2)), '已过 1 天');
    expect(event.dateLabel, '1月1日 周五 09:30');
  });

  test('round-trips through database map', () {
    final event = CountdownEvent.create(
      title: '报名截止',
      targetDate: '2027-06-09',
      note: '记得带材料',
      color: '#22C08A',
      pinToWidget: true,
    );
    final restored = CountdownEvent.fromMap(event.toMap());
    expect(restored.title, event.title);
    expect(restored.targetDate, event.targetDate);
    expect(restored.note, event.note);
    expect(restored.color, event.color);
    expect(restored.pinToWidget, isTrue);
  });
}
