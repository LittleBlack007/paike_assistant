import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateUtilsX {
  static const List<String> weekNames = ['', '一', '二', '三', '四', '五', '六', '日'];

  static String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String monthKey(DateTime d) => DateFormat('yyyy-MM').format(d);
  static String monthLabel(DateTime d) => '${d.year}年${d.month}月';
  static String dayLabel(DateTime d) => '${d.month}月${d.day}日';

  static DateTime monthOf(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime addMonths(DateTime m, int delta) =>
      DateTime(m.year, m.month + delta, 1);

  static DateTime parseDate(String key) {
    final p = key.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  static bool isValidDate(String key) {
    final date = DateTime.tryParse(key);
    return date != null && dateKey(date) == key;
  }

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // 按日历日期计数，避免夏令时切换导致一天只有 23 小时。
  static int daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;

  static String weekdayLabel(int weekday) => weekNames[weekday];

  static List<DateTime> gridDays(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final start = DateTime(first.year, first.month, 2 - first.weekday);
    return List.generate(
        42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  static final RegExp timeRegex = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  static bool isValidTime(String s) => timeRegex.hasMatch(s);

  static int timeToMinutes(String hhmm) {
    if (!isValidTime(hhmm)) return -1;
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static int durationMinutes(String start, String end) {
    final from = timeToMinutes(start);
    final to = timeToMinutes(end);
    return from < 0 || to < 0 ? 0 : to - from;
  }

  static String minutesToHhmm(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static TimeOfDay parseTimeOfDay(String s) {
    final p = s.split(':');
    if (p.length != 2) return const TimeOfDay(hour: 0, minute: 0);
    final hour = int.tryParse(p[0]);
    final minute = int.tryParse(p[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return const TimeOfDay(hour: 0, minute: 0);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }
}
