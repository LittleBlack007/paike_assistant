import 'package:flutter/services.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/services/holiday_service.dart';

/// 与原生桌面小组件之间的数据桥。
/// 小组件运行在独立进程中，无法直接访问 App 的数据库，因此由 App 在启动和
/// 回到前台时把展示数据写入共享存储，原生侧再按当天日期计算倒计时。
/// 若有「置顶到小组件」的自定义倒计时日程，则优先展示最近的一个；否则展示节假日倒计时。
class WidgetBridge {
  static const MethodChannel _channel =
      MethodChannel('com.paike.paike_assistant/widget');

  static Future<void> syncHolidayCountdown({
    DateTime? now,
    List<CountdownEvent>? countdowns,
  }) async {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    final pinned = <CountdownEvent>[
      ...?countdowns?.where((c) => c.pinToWidget && !c.date.isBefore(today)),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final HolidayInfo? holiday;
    final String name;
    final String dateLabel;
    final DateTime targetDate;

    if (pinned.isNotEmpty) {
      final event = pinned.first;
      holiday = null;
      name = event.title;
      targetDate = event.date;
      dateLabel = HolidayInfo(
        name: event.title,
        date: event.date,
        category: '倒计时日程',
      ).dateLabel;
    } else {
      holiday = HolidayService.nextHoliday(now: current);
      if (holiday == null) return;
      name = holiday.name;
      targetDate = holiday.date;
      dateLabel = holiday.dateLabel;
    }

    final followingHoliday =
        HolidayService.nextHoliday(now: targetDate.add(const Duration(days: 1)));
    final nextPinned = pinned.length > 1 ? pinned[1] : null;
    final nextName = nextPinned?.title ?? followingHoliday?.shortName ?? '';
    final nextDate = nextPinned?.date ?? followingHoliday?.date;

    try {
      await _channel.invokeMethod('updateHolidayWidget', <String, Object?>{
        'name': name,
        'date_label': dateLabel,
        'lunar_label': HolidayService.lunarFullLabel(targetDate),
        'target_year': targetDate.year,
        'target_month': targetDate.month,
        'target_day': targetDate.day,
        'next_name': nextName,
        'next_year': nextDate?.year ?? 0,
        'next_month': nextDate?.month ?? 1,
        'next_day': nextDate?.day ?? 1,
        'updated_at': current.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // 当前平台没有原生实现时静默跳过。
    } catch (_) {
      // 小组件同步失败不影响主 App 使用。
    }
  }
}
