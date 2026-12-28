import 'dart:convert';

import 'package:paike_assistant/utils/date_utils.dart';
import 'package:uuid/uuid.dart';

enum TemplateRepeatMode { weekly, specificDates }

extension TemplateRepeatModeX on TemplateRepeatMode {
  String get dbValue =>
      this == TemplateRepeatMode.specificDates ? 'specific_dates' : 'weekly';
}

TemplateRepeatMode templateRepeatModeFrom(String? value) =>
    value == 'specific_dates'
        ? TemplateRepeatMode.specificDates
        : TemplateRepeatMode.weekly;

class CourseTemplate {
  final String id;
  final String name;
  final String? groupId;
  final TemplateRepeatMode repeatMode;
  final List<int> weekdays;
  final List<String> specificDates;
  final String startTime;
  final String endTime;
  final String location;
  final String color;
  final List<String> defaultStudentIds;
  final int? deletedAt;
  final int createdAt;
  final int updatedAt;

  const CourseTemplate({
    required this.id,
    required this.name,
    this.groupId,
    this.repeatMode = TemplateRepeatMode.weekly,
    this.weekdays = const [],
    this.specificDates = const [],
    required this.startTime,
    required this.endTime,
    this.location = '',
    required this.color,
    this.defaultStudentIds = const [],
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDeleted => deletedAt != null;
  bool get isDateBased => repeatMode == TemplateRepeatMode.specificDates;
  int get durationMinutes => DateUtilsX.durationMinutes(startTime, endTime);
  String get weekdaysText =>
      weekdays.map((w) => '周${DateUtilsX.weekdayLabel(w)}').join('/');
  String get specificDatesText => specificDates.isEmpty
      ? '未指定日期'
      : specificDates.map(dateLabelOf).join('、');
  String get scheduleText => isDateBased ? specificDatesText : weekdaysText;
  String get repeatModeLabel => isDateBased ? '指定日期' : '按星期几';

  bool hasSchedule() => isDateBased
      ? specificDates.isNotEmpty
      : weekdays.isNotEmpty;

  bool matchesDate(DateTime day) => isDateBased
      ? specificDates.contains(DateUtilsX.dateKey(day))
      : weekdays.contains(day.weekday);

  static String dateLabelOf(String key) {
    final d = DateUtilsX.parseDate(key);
    return '${d.month}/${d.day} 周${DateUtilsX.weekdayLabel(d.weekday)}';
  }

  factory CourseTemplate.create({
    required String name,
    String? groupId,
    TemplateRepeatMode repeatMode = TemplateRepeatMode.weekly,
    List<int> weekdays = const [],
    List<String> specificDates = const [],
    required String startTime,
    required String endTime,
    String location = '',
    required String color,
    List<String> defaultStudentIds = const [],
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return CourseTemplate(
      id: const Uuid().v4(),
      name: name.trim(),
      groupId: groupId,
      repeatMode: repeatMode,
      weekdays: List<int>.from(weekdays)..sort(),
      specificDates: List<String>.from(specificDates)..sort(),
      startTime: startTime,
      endTime: endTime,
      location: location.trim(),
      color: color,
      defaultStudentIds: List<String>.from(defaultStudentIds),
      createdAt: now,
      updatedAt: now,
    );
  }

  CourseTemplate copyWith({
    String? name,
    String? groupId,
    bool clearGroupId = false,
    TemplateRepeatMode? repeatMode,
    List<int>? weekdays,
    List<String>? specificDates,
    String? startTime,
    String? endTime,
    String? location,
    String? color,
    List<String>? defaultStudentIds,
    int? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return CourseTemplate(
      id: id,
      name: name ?? this.name,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      repeatMode: repeatMode ?? this.repeatMode,
      weekdays: weekdays ?? this.weekdays,
      specificDates: specificDates ?? this.specificDates,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      color: color ?? this.color,
      defaultStudentIds: defaultStudentIds ?? this.defaultStudentIds,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'group_id': groupId,
        'repeat_mode': repeatMode.dbValue,
        'weekdays': jsonEncode(weekdays),
        'specific_dates': jsonEncode(specificDates),
        'start_time': startTime,
        'end_time': endTime,
        'location': location,
        'color': color,
        'default_student_ids': jsonEncode(defaultStudentIds),
        'deleted_at': deletedAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory CourseTemplate.fromMap(Map<String, Object?> m) => CourseTemplate(
        id: m['id'] as String,
        name: m['name'] as String,
        groupId: m['group_id'] as String?,
        repeatMode: templateRepeatModeFrom(m['repeat_mode'] as String?),
        weekdays: (jsonDecode(m['weekdays'] as String) as List<dynamic>)
            .map((e) => e as int)
            .toList(),
        specificDates: m['specific_dates'] is String
            ? (jsonDecode(m['specific_dates'] as String) as List<dynamic>)
                .map((e) => e as String)
                .toList()
            : const [],
        startTime: m['start_time'] as String,
        endTime: m['end_time'] as String,
        location: (m['location'] as String?) ?? '',
        color: m['color'] as String,
        defaultStudentIds: (jsonDecode(m['default_student_ids'] as String) as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        deletedAt: m['deleted_at'] as int?,
        createdAt: m['created_at'] as int,
        updatedAt: m['updated_at'] as int,
      );
}
