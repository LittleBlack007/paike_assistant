import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/countdown_event.dart';

void main() {
  test('重复日程不会倒推到首次目标日期之前', () {
    for (final mode in [CountdownRepeatMode.solar, CountdownRepeatMode.lunar]) {
      final event = CountdownEvent.create(
        title: '周年纪念',
        targetDate: '2027-10-01',
        repeatMode: mode,
      );
      expect(event.nextDate(DateTime(2026, 1)), DateTime(2027, 10, 1));
    }
  });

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
    expect(restored.repeatMode, CountdownRepeatMode.none);
  });

  test('solar repeat rolls to the same month/day next year', () {
    final event = CountdownEvent.create(
      title: '周年日',
      targetDate: '2026-12-25',
      repeatMode: CountdownRepeatMode.solar,
    );
    expect(event.isRepeating, isTrue);
    expect(event.nextDate(DateTime(2026, 12, 24)), DateTime(2026, 12, 25));
    expect(event.nextDate(DateTime(2026, 12, 26)), DateTime(2027, 12, 25));
    expect(event.daysUntil(DateTime(2026, 12, 26)), 364);
  });

  test('lunar repeat follows the lunar calendar each year', () {
    // 2026-02-17 为农历正月初一，次年正月初一为 2027-02-06。
    final event = CountdownEvent.create(
      title: '生日',
      targetDate: '2026-02-17',
      repeatMode: CountdownRepeatMode.lunar,
    );
    expect(event.nextDate(DateTime(2027, 1, 1)), DateTime(2027, 2, 6));
    expect(event.nextDate(DateTime(2027, 3, 1)), DateTime(2028, 1, 26));
  });

  test('repeat mode round-trips through database map', () {
    final event = CountdownEvent.create(
      title: '中秋',
      targetDate: '2026-09-25',
      repeatMode: CountdownRepeatMode.lunar,
    );
    final restored = CountdownEvent.fromMap(event.toMap());
    expect(restored.repeatMode, CountdownRepeatMode.lunar);
  });
}
