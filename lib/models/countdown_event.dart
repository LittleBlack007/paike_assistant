import 'package:flutter/material.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:uuid/uuid.dart';

/// 用户自定义的倒计时日程（考试、报名截止、演出、开课日等）。
class CountdownEvent {
  final String id;
  final String title;
  final String targetDate; // yyyy-MM-dd
  final String targetTime; // HH:mm，可为空
  final String note;
  final String color;
  final bool pinToWidget;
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
  }) {
    return CountdownEvent(
      id: id,
      title: title?.trim() ?? this.title,
      targetDate: targetDate ?? this.targetDate,
      targetTime: targetTime ?? this.targetTime,
      note: note?.trim() ?? this.note,
      color: color ?? this.color,
      pinToWidget: pinToWidget ?? this.pinToWidget,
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
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  DateTime get date => DateUtilsX.parseDate(targetDate);

  Color get colorValue => AppColors.fromHex(color);

  /// 距离目标日期的自然日天数；当天为 0，已过去为负数。
  int daysUntil([DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    return date.difference(today).inDays;
  }

  String get dateLabel {
    final timePart = targetTime.isEmpty ? '' : ' $targetTime';
    return '${date.month}月${date.day}日 '
        '周${DateUtilsX.weekdayLabel(date.weekday)}$timePart';
  }

  /// 列表与卡片里的大号倒计时文案。
  String countdownText([DateTime? now]) {
    final days = daysUntil(now);
    if (days == 0) return '今天';
    if (days < 0) return '已过 ${-days} 天';
    return '$days';
  }
}
