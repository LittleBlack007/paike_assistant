import 'dart:convert';

import 'package:paike_assistant/utils/date_utils.dart';
import 'package:uuid/uuid.dart';

class CourseTemplate {
  final String id;
  final String name;
  final List<int> weekdays;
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
    required this.weekdays,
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
  int get durationMinutes => DateUtilsX.durationMinutes(startTime, endTime);
  String get weekdaysText => weekdays.map((w) => '周${DateUtilsX.weekdayLabel(w)}').join('/');

  factory CourseTemplate.create({
    required String name,
    required List<int> weekdays,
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
      weekdays: List<int>.from(weekdays)..sort(),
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
    List<int>? weekdays,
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
      weekdays: weekdays ?? this.weekdays,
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
        'weekdays': jsonEncode(weekdays),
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
        weekdays: (jsonDecode(m['weekdays'] as String) as List<dynamic>)
            .map((e) => e as int)
            .toList(),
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
