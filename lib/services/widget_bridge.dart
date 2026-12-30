import 'package:flutter/services.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/services/holiday_service.dart';

/// 小组件上的一条展示项：倒计时日程或节假日。
class _WidgetItem {
  final String name;
  final DateTime date;
  final CountdownEvent? event;
  final HolidayInfo? holiday;

  const _WidgetItem({
    required this.name,
    required this.date,
    this.event,
    this.holiday,
  });
}

/// 与原生桌面小组件之间的数据桥。
/// 由 App 在数据变化或跨天时把展示数据写入共享存储，原生侧按当天日期计算倒计时。
/// 展示规则：全部未结束的倒计时与未来节假日放在一起按日期就近展示；
/// 开启「置顶到小组件」的倒计时优先展示，时间过后或取消置顶即退出小组件。
class WidgetBridge {
  static const MethodChannel _channel =
      MethodChannel('com.paike.paike_assistant/widget');

  /// 读取数据库中的倒计时日程；读取失败返回 null。
  /// 调用方在读取失败时跳过本次同步，避免异常时覆盖小组件数据。
  static Future<List<CountdownEvent>?> _loadCountdowns() async {
    try {
      return await AppRepository().getCountdowns();
    } catch (_) {
      return null;
    }
  }

  /// 小组件同步是“尽力而为”的旁路任务：任何异常都不允许外抛，
  /// 否则调用方（启动流程、生命周期回调）会被打断甚至白屏。
  static Future<bool> syncHolidayCountdown({
    DateTime? now,
    List<CountdownEvent>? countdowns,
  }) async {
    try {
      final current = now ?? DateTime.now();
      final today = DateTime(current.year, current.month, current.day);
      // 未显式传入时从数据库读取，避免启动/回到前台时误覆盖小组件数据。
      final events = countdowns ?? await _loadCountdowns();
      if (events == null) return false;

      // 全部未结束的倒计时（无论是否置顶）都参与小组件展示。
      final countdownItems = <_WidgetItem>[];
      for (final event in events) {
        final date = event.nextDate(current);
        if (!date.isBefore(today)) {
          countdownItems
              .add(_WidgetItem(name: event.title, date: date, event: event));
        }
      }
      // 未来的节假日同样参与就近展示。
      final holidayItems = <_WidgetItem>[
        for (final holiday in HolidayService.holidaysAround(current))
          if (!holiday.date.isBefore(today))
            _WidgetItem(
              name: holiday.name,
              date: holiday.date,
              holiday: holiday,
            ),
      ];

      final all = <_WidgetItem>[...countdownItems, ...holidayItems]
        ..sort((a, b) => a.date.compareTo(b.date));

      // 置顶的倒计时优先展示；否则就近展示（倒计时与节假日一起比较）。
      final pinned = countdownItems.where((i) => i.event!.pinToWidget).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      final main = pinned.isNotEmpty
          ? pinned.first
          : (all.isNotEmpty ? all.first : null);
      if (main == null) return false;

      // “下一个”取主展示项之后最近的一条（倒计时与节假日都算）。
      _WidgetItem? next;
      for (final item in all) {
        if (identical(item, main)) continue;
        if (item.date.isAfter(main.date)) {
          next = item;
          break;
        }
      }

      final targetDate = main.date;
      final dateLabel = main.holiday?.dateLabel ??
          HolidayInfo(
            name: main.name,
            date: main.date,
            category: '倒计时日程',
          ).dateLabel;

      await _channel
          .invokeMethod<void>('updateHolidayWidget', <String, Object?>{
        'name': main.name,
        'date_label': dateLabel,
        'lunar_label': HolidayService.lunarFullLabel(targetDate),
        'target_year': targetDate.year,
        'target_month': targetDate.month,
        'target_day': targetDate.day,
        'next_name': next?.name ?? '',
        'next_year': next?.date.year ?? 0,
        'next_month': next?.date.month ?? 1,
        'next_day': next?.date.day ?? 1,
        'updated_at': current.millisecondsSinceEpoch,
      }).timeout(const Duration(seconds: 5));
      return true;
    } on MissingPluginException {
      // 当前平台没有原生实现时静默跳过。
      return false;
    } catch (_) {
      // 同步失败不影响主 App 使用，小组件保留上一次的数据。
      return false;
    }
  }
}
