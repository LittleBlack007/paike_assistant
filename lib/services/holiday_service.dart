import 'package:lunar/lunar.dart';
import 'package:paike_assistant/utils/date_utils.dart';

/// 节假日信息：日历与桌面小组件共用。
class HolidayInfo {
  final String name;
  final String shortName;
  final DateTime date;
  final String category;

  const HolidayInfo({
    required this.name,
    String? shortName,
    required this.date,
    required this.category,
  }) : shortName = shortName ?? name;

  /// 距离该节假日的自然日天数；当天为 0，已过去为负数。
  int daysUntil(DateTime now) => DateUtilsX.daysBetween(now, date);

  String get dateLabel =>
      '${date.year}.${date.month.toString().padLeft(2, '0')}.'
      '${date.day.toString().padLeft(2, '0')} ${_weekday(date.weekday)}';

  static String _weekday(int w) => const [
        '周一',
        '周二',
        '周三',
        '周四',
        '周五',
        '周六',
        '周日',
      ][w - 1];
}

/// 公历节日白名单（映射到简短展示名）。
const Map<String, String> _solarFestivals = {
  '元旦节': '元旦',
  '劳动节': '劳动节',
  '国庆节': '国庆节',
};

/// 农历节日白名单。
const Set<String> _lunarFestivals = {
  '春节',
  '元宵节',
  '端午节',
  '七夕节',
  '中秋节',
  '重阳节',
  '除夕',
  '腊八节',
};

/// 日历格子内使用的两字简称。
const Map<String, String> _shortNames = {
  '元旦': '元旦',
  '劳动节': '劳动节',
  '国庆节': '国庆',
  '春节': '春节',
  '元宵节': '元宵',
  '端午节': '端午',
  '七夕节': '七夕',
  '中秋节': '中秋',
  '重阳节': '重阳',
  '除夕': '除夕',
  '腊八节': '腊八',
  '清明': '清明',
};

const Set<String> _statutoryHolidays = {
  '元旦',
  '春节',
  '清明',
  '劳动节',
  '端午节',
  '中秋节',
  '国庆节',
};

/// 统一节假日与农历查询，基于 lunar 库离线计算，日历与小组件共用。
class HolidayService {
  static final Map<int, List<HolidayInfo>> _yearCache = {};

  /// 查询某一天的节日（含节气清明、公历法定节日、农历与传统节日）。
  static HolidayInfo? holidayOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final solar = Solar.fromYmd(day.year, day.month, day.day);
    final lunar = solar.getLunar();

    String? name;
    if (lunar.getJieQi() == '清明') {
      name = '清明';
    }
    if (name == null) {
      for (final festival in solar.getFestivals()) {
        final mapped = _solarFestivals[festival];
        if (mapped != null) {
          name = mapped;
          break;
        }
      }
    }
    if (name == null) {
      for (final festival in lunar.getFestivals()) {
        if (_lunarFestivals.contains(festival)) {
          name = festival;
          break;
        }
      }
    }
    if (name == null) return null;

    return HolidayInfo(
      name: name,
      shortName: _shortNames[name] ?? name,
      date: day,
      category: _statutoryHolidays.contains(name) ? '法定节假日' : '传统节日',
    );
  }

  /// 完整农历，如「腊月廿一」「闰六月十五」。
  static String lunarFullLabel(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final lunar = Lunar.fromDate(day);
    return '${lunar.getMonthInChinese()}月${lunar.getDayInChinese()}';
  }

  /// 日历格子里的短农历：初一显示月名，其余显示日名。
  static String lunarLabel(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final lunar = Lunar.fromDate(day);
    final dayName = lunar.getDayInChinese();
    return dayName == '初一' ? '${lunar.getMonthInChinese()}月' : dayName;
  }

  /// 当日副标题，如「腊月廿一」或「正月初一 · 春节」。
  static String daySubtitle(DateTime date) {
    final holiday = holidayOn(date);
    final lunar = lunarFullLabel(date);
    return holiday == null ? lunar : '$lunar · ${holiday.name}';
  }

  /// 指定年份的全部展示节日，按日期升序。
  static List<HolidayInfo> holidaysInYear(int year) {
    return _yearCache.putIfAbsent(year, () {
      // 常用范围为四年，额外保留两年供跨年切换，避免长期运行时无限增长。
      if (_yearCache.length >= 6) _yearCache.remove(_yearCache.keys.first);
      final items = <HolidayInfo>[];
      for (var month = 1; month <= 12; month++) {
        final daysInMonth = DateTime(year, month + 1, 0).day;
        for (var day = 1; day <= daysInMonth; day++) {
          final holiday = holidayOn(DateTime(year, month, day));
          if (holiday != null) items.add(holiday);
        }
      }
      return items;
    });
  }

  /// 覆盖前后数年的全部节日，按日期升序排列。
  static List<HolidayInfo> holidaysAround(DateTime now) {
    final items = <HolidayInfo>[];
    for (final year in {now.year - 1, now.year, now.year + 1, now.year + 2}) {
      items.addAll(holidaysInYear(year));
    }
    items.sort((a, b) => a.date.compareTo(b.date));
    return items;
  }

  /// 下一个尚未到来的节日（当天视为「今天」，仍返回该节日）。
  static HolidayInfo? nextHoliday({DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    for (final holiday in holidaysAround(current)) {
      if (!holiday.date.isBefore(today)) return holiday;
    }
    return null;
  }

  /// 指定节日之后的下一个节日。
  static HolidayInfo? holidayAfter(HolidayInfo current, {DateTime? now}) {
    final list = holidaysAround(now ?? DateTime.now());
    final index = list.indexWhere((h) =>
        h.name == current.name &&
        h.date.year == current.date.year &&
        h.date.month == current.date.month &&
        h.date.day == current.date.day);
    if (index < 0 || index + 1 >= list.length) return null;
    return list[index + 1];
  }
}
