import 'dart:convert';

import 'package:paike_assistant/utils/date_utils.dart';
import 'package:uuid/uuid.dart';

enum LessonStatus { normal, cancelled }

enum LessonSource { manual, batch, copyLastMonth }

extension LessonStatusX on LessonStatus {
  String get value => this == LessonStatus.cancelled ? 'cancelled' : 'normal';
}

extension LessonSourceX on LessonSource {
  String get value {
    switch (this) {
      case LessonSource.manual:
        return 'manual';
      case LessonSource.batch:
        return 'batch';
      case LessonSource.copyLastMonth:
        return 'copy_last_month';
    }
  }
}

LessonStatus lessonStatusFrom(String s) =>
    s == 'cancelled' ? LessonStatus.cancelled : LessonStatus.normal;

LessonSource lessonSourceFrom(String s) {
  switch (s) {
    case 'batch':
      return LessonSource.batch;
    case 'copy_last_month':
      return LessonSource.copyLastMonth;
    default:
      return LessonSource.manual;
  }
}

class Lesson {
  final String id;
  final String date;
  final String? templateId;
  final String name;
  final String startTime;
  final String endTime;
  final String location;
  final String color;
  final List<String> studentIds;
  final LessonStatus status;
  final LessonSource source;
  final int createdAt;
  final int updatedAt;

  const Lesson({
    required this.id,
    required this.date,
    this.templateId,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.location = '',
    required this.color,
    this.studentIds = const [],
    this.status = LessonStatus.normal,
    this.source = LessonSource.manual,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCancelled => status == LessonStatus.cancelled;
  int get durationMinutes => DateUtilsX.durationMinutes(startTime, endTime);

  factory Lesson.create({
    String? id,
    required String date,
    String? templateId,
    required String name,
    required String startTime,
    required String endTime,
    String location = '',
    required String color,
    List<String> studentIds = const [],
    LessonStatus status = LessonStatus.normal,
    LessonSource source = LessonSource.manual,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Lesson(
      id: id ?? const Uuid().v4(),
      date: date,
      templateId: templateId,
      name: name.trim(),
      startTime: startTime,
      endTime: endTime,
      location: location.trim(),
      color: color,
      studentIds: studentIds.toSet().toList(),
      status: status,
      source: source,
      createdAt: now,
      updatedAt: now,
    );
  }

  Lesson copyWith({
    String? date,
    String? templateId,
    bool clearTemplateId = false,
    String? name,
    String? startTime,
    String? endTime,
    String? location,
    String? color,
    List<String>? studentIds,
    LessonStatus? status,
  }) {
    return Lesson(
      id: id,
      date: date ?? this.date,
      templateId: clearTemplateId ? null : (templateId ?? this.templateId),
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      color: color ?? this.color,
      studentIds: studentIds?.toSet().toList() ?? this.studentIds,
      status: status ?? this.status,
      source: source,
      createdAt: createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'template_id': templateId,
        'name': name,
        'start_time': startTime,
        'end_time': endTime,
        'location': location,
        'color': color,
        'student_ids': jsonEncode(studentIds),
        'status': status.value,
        'source': source.value,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Lesson.fromMap(Map<String, Object?> m) => Lesson(
        id: m['id'] as String,
        date: m['date'] as String,
        templateId: m['template_id'] as String?,
        name: m['name'] as String,
        startTime: m['start_time'] as String,
        endTime: m['end_time'] as String,
        location: (m['location'] as String?) ?? '',
        color: m['color'] as String,
        studentIds: (jsonDecode(m['student_ids'] as String) as List<dynamic>)
            .map((e) => e as String)
            .toSet()
            .toList(),
        status: lessonStatusFrom(m['status'] as String? ?? 'normal'),
        source: lessonSourceFrom(m['source'] as String? ?? 'manual'),
        createdAt: m['created_at'] as int,
        updatedAt: m['updated_at'] as int,
      );
}
