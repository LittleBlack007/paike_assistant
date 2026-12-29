import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/services/holiday_service.dart';

void main() {
  test('returns the next upcoming holiday with calendar-day countdown', () {
    final holiday = HolidayService.nextHoliday(now: DateTime(2026, 12, 29));
    expect(holiday, isNotNull);
    expect(holiday!.name, '元旦');
    expect(holiday.date, DateTime(2027, 1, 1));
    expect(holiday.daysUntil(DateTime(2026, 12, 29)), 3);
    expect(holiday.dateLabel, contains('周五'));
  });

  test('treats the holiday itself as day zero', () {
    final holiday = HolidayService.nextHoliday(now: DateTime(2027, 1, 1));
    expect(holiday!.name, '元旦');
    expect(holiday.daysUntil(DateTime(2027, 1, 1)), 0);
    expect(HolidayService.daySubtitle(DateTime(2027, 1, 1)), '冬月廿四 · 元旦');
  });

  test('resolves lunar dates, lunar festivals and the day after', () {
    expect(HolidayService.lunarFullLabel(DateTime(2026, 12, 29)), '冬月廿一');
    expect(HolidayService.lunarLabel(DateTime(2026, 12, 29)), '廿一');

    final newYearEve = HolidayService.nextHoliday(now: DateTime(2027, 2, 5));
    expect(newYearEve!.name, '除夕');
    expect(newYearEve.daysUntil(DateTime(2027, 2, 5)), 0);

    final spring = HolidayService.holidayAfter(newYearEve);
    expect(spring!.name, '春节');
    expect(spring.date, DateTime(2027, 2, 6));
    expect(spring.daysUntil(DateTime(2027, 2, 5)), 1);
    expect(HolidayService.lunarFullLabel(spring.date), '正月初一');
    expect(HolidayService.lunarLabel(spring.date), '正月');
    expect(HolidayService.daySubtitle(spring.date), '正月初一 · 春节');

    final lantern = HolidayService.holidayAfter(spring);
    expect(lantern!.name, '元宵节');
    expect(lantern.shortName, '元宵');
    expect(lantern.date, DateTime(2027, 2, 20));
  });

  test('resolves solar term Qingming and statutory lunar holidays', () {
    final qingming = HolidayService.holidayOn(DateTime(2027, 4, 5));
    expect(qingming!.name, '清明');
    expect(qingming.category, '法定节假日');

    final dragonBoat = HolidayService.holidayOn(DateTime(2027, 6, 9));
    expect(dragonBoat!.shortName, '端午');
    expect(dragonBoat.category, '法定节假日');

    final midAutumn = HolidayService.holidayOn(DateTime(2027, 9, 15));
    expect(midAutumn!.shortName, '中秋');
    expect(midAutumn.category, '法定节假日');
  });
}
