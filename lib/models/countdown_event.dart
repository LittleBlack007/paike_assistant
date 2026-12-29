import 'package:flutter/material.dart';
import 'package:lunar/lunar.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:uuid/uuid.dart';

/// 倒计时的重复方式：不重复、按公历（新历）每年重复、按农历每年重复。
enum CountdownRepeatMode { none, solar, lunar }

extension CountdownRepeatModeX on CountdownRepeatMode {
  String get dbValue => switch (this) {
        CountdownRepeatMode.solar => 'solar',
        CountdownRepeatMode.lunar => 'lunar',
        CountdownRepeatMode.none => 'none',
      };

  String get label => switch (this) {
        CountdownRepeatMode.solar => '新历重复',
        CountdownRepeatMode.lunar => '农历重复',
        CountdownRepeatMode.none => '不重复',
      };
}

CountdownRepeatMode countdownRepeatModeFrom(String? value) => switch (value) {
      'solar' => CountdownRepeatMode.solar,
      'lunar' => CountdownRepeatMode.lunar,
      _ => CountdownRepeatMode.none,
    };

/// 用户自定义的倒计时日程（考试、报名截止、演出、开课日等）。
class CountdownEvent {
  final String id;
  final String title;
  final String targetDate; // yyyy-MM-dd
  final String targetTime; // HH:mm，可为空
  final String note;
  final String color;
  final bool pinToWidget;
  final CountdownRepeatMode repeatMode;
  final int createdAt;
  final int updatedAt;

  const CountdownEvent({
    required this.id,
    required this.title,
    required this.targetDate,
    this.targetTime = '',
    this.note = '',
    this.color = '#4F6EF7',
    this.pinToWidget = false,
    this.repeatMode = CountdownRepeatMode.none,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CountdownEvent.create({
    required String title,
    required String targetDate,
    String targetTime = '',
    String note = '',
    String color = '#4F6EF7',
    bool pinToWidget = false,
    CountdownRepeatMode repeatMode = CountdownRepeatMode.none,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return CountdownEvent(
      id: const Uuid().v4(),
      title: title.trim(),
      targetDate: targetDate,
      targetTime: targetTime,
      note: note.trim(),
      color: color,
      pinToWidget: pinToWidget,
      repeatMode: repeatMode,
      createdAt: now,
      updatedAt: now,
    );
  }

  CountdownEvent copyWith({
    String? title,
    String? targetDate,
    String? targetTime,
    String? note,
    String? color,
    bool? pinToWidget,
    CountdownRepeatMode? repeatMode,
  }) {
    return CountdownEvent(
      id: id,
      title: title?.trim() ?? this.title,
      targetDate: targetDate ?? this.targetDate,
      targetTime: targetTime ?? this.targetTime,
      note: note?.trim() ?? this.note,
      color: color ?? this.color,
      pinToWidget: pinToWidget ?? this.pinToWidget,
      repeatMode: repeatMode ?? this.repeatMode,
      createdAt: createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory CountdownEvent.fromMap(Map<String, Object?> map) => CountdownEvent(
        id: map['id'] as String,
        title: map['title'] as String,
        targetDate: map['target_date'] as String,
        targetTime: (map['target_time'] as String?) ?? '',
        note: (map['note'] as String?) ?? '',
        color: (map['color'] as String?) ?? '#4F6EF7',
        pinToWidget: ((map['pin_to_widget'] as int?) ?? 0) == 1,
        repeatMode: countdownRepeatModeFrom(map['repeat_mode'] as String?),
        createdAt: (map['created_at'] as int?) ?? 0,
        updatedAt: (map['updated_at'] as int?) ?? 0,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'target_date': targetDate,
        'target_time': targetTime,
        'note': note,
        'color': color,
        'pin_to_widget': pinToWidget ? 1 : 0,
        'repeat_mode': repeatMode.dbValue,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  DateTime get date => DateUtilsX.parseDate(targetDate);

  Color get colorValue => AppColors.fromHex(color);

  bool get isRepeating => repeatMode != CountdownRepeatMode.none;

  /// 下一次尚未过去的目标日期；当天视为「今天」。
  /// 重复日程会自动滚动到下一个重复日，非重复日程返回原始日期。
  DateTime nextDate([DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    switch (repeatMode) {
      case CountdownRepeatMode.solar:
        return _nextSolarOccurrence(date, today);
      case CountdownRepeatMode.lunar:
        return _nextLunarOccurrence(date, today);
      case CountdownRepeatMode.none:
        return date;
    }
  }

  /// 距离目标日期的自然日天数；当天为 0，已过去为负数。
  int daysUntil([DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = nextDate(current);
    return DateTime(target.year, target.month, target.day)
        .difference(today)
        .inDays;
  }

  String get dateLabel {
    final d = nextDate();
    final timePart = targetTime.isEmpty ? '' : ' $targetTime';
    final yearPart = isRepeating ? '${d.year}年' : '';
    return '$yearPart${d.month}月${d.day}日 '
        '周${DateUtilsX.weekdayLabel(d.weekday)}$timePart';
  }

  /// 列表与卡片里的大号倒计时文案。
  String countdownText([DateTime? now]) {
    final days = daysUntil(now);
    if (days == 0) return '今天';
    if (days < 0) return '已过 ${-days} 天';
    return '$days';
  }
}

/// 公历（新历）重复：取当年同月同日；若已过则顺延一年。
DateTime _nextSolarOccurrence(DateTime base, DateTime today) {
  var candidate = DateTime(today.year, base.month, base.day);
  if (candidate.isBefore(today)) {
    candidate = DateTime(today.year + 1, base.month, base.day);
  }
  return candidate;
}

/// 农历重复：按基准日的农历月/日换算到对应年份，若已过则顺延一年。
DateTime _nextLunarOccurrence(DateTime base, DateTime today) {
  final lunar = Lunar.fromDate(base);
  final lMonth = lunar.getMonth(); // 闰月为负数
  final lDay = lunar.getDay();
  // 以“今天的农历年份”为基准推算，避免在春节前（公历年已翻年、农历年未翻年）
  // 误跳到下一年而错整一年。
  final todayLunarYear = Lunar.fromDate(today).getYear();
  var candidate = _lunarToSolar(todayLunarYear, lMonth, lDay);
  if (candidate.isBefore(today)) {
    candidate = _lunarToSolar(todayLunarYear + 1, lMonth, lDay);
  }
  return candidate;
}

/// 将农历月/日换算为指定年份的公历日期。
DateTime _lunarToSolar(int year, int lMonth, int lDay) {
  final month = _resolveLunarMonth(year, lMonth);
  final lunarMonth = LunarYear.fromYear(year).getMonth(month);
  // 小月（29 天）不含某些大月日期时，取当月最后一天，避免越界。
  final day = lunarMonth != null && lDay > lunarMonth.getDayCount()
      ? lunarMonth.getDayCount()
      : lDay;
  final lunar = Lunar.fromYmd(year, month, day);
  final solar = lunar.getSolar();
  return DateTime(solar.getYear(), solar.getMonth(), solar.getDay());
}

/// 闰月年份若无对应闰月，则回退到同名平月。
int _resolveLunarMonth(int year, int lMonth) {
  if (lMonth >= 0) return lMonth;
  final leap = LunarYear.fromYear(year).getLeapMonth();
  return leap == -lMonth ? lMonth : -lMonth;
}
