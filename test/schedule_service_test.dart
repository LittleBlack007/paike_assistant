import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/mini_xlsx.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

CourseTemplate makeTemplate({
  required String id,
  required String name,
  String? groupId,
  List<int> weekdays = const [],
  TemplateRepeatMode repeatMode = TemplateRepeatMode.weekly,
  List<String> specificDates = const [],
  String start = '14:00',
  String end = '15:00',
  int? deletedAt,
}) =>
    CourseTemplate(
      id: id,
      name: name,
      groupId: groupId,
      repeatMode: repeatMode,
      weekdays: weekdays,
      specificDates: specificDates,
      startTime: start,
      endTime: end,
      location: '3号教室',
      color: '#4F6EF7',
      deletedAt: deletedAt,
      createdAt: 0,
      updatedAt: 0,
    );

Lesson makeLesson({
  required String id,
  required String date,
  String start = '14:00',
  String end = '15:00',
  String name = '钢琴一对一',
  String? templateId = 't1',
  List<String> studentIds = const ['s1'],
  LessonStatus status = LessonStatus.normal,
}) =>
    Lesson(
      id: id,
      date: date,
      templateId: templateId,
      name: name,
      startTime: start,
      endTime: end,
      color: '#4F6EF7',
      studentIds: studentIds,
      status: status,
      createdAt: 0,
      updatedAt: 0,
    );

void main() {
  group('DateUtilsX', () {
    test('时长由开始/结束时间计算', () {
      expect(DateUtilsX.durationMinutes('14:00', '15:30'), 90);
      expect(DateUtilsX.durationMinutes('09:30', '10:30'), 60);
      expect(DateUtilsX.isValidTime('24:00'), false);
      expect(DateUtilsX.isValidTime('14:05'), true);
      expect(DateUtilsX.durationMinutes('bad', '12:00'), 0);
      expect(DateUtilsX.parseTimeOfDay('bad'),
          const TimeOfDay(hour: 0, minute: 0));
      expect(DateUtilsX.parseTimeOfDay('25:00'),
          const TimeOfDay(hour: 0, minute: 0));
    });

    test('月历网格始终从周一开始且覆盖整月', () {
      final days = DateUtilsX.gridDays(DateTime(2026, 1, 1));
      expect(days.length, 42);
      expect(days.first.weekday, 1);
      expect(days.first, DateTime(2025, 12, 29));
      expect(days.any((d) => d.month == 1 && d.day == 31), true);
    });
  });

  group('ScheduleService.generateBatchLessons', () {
    test('预览先应用调时与删除，再判断已有课程和模板冲突', () {
      final month = DateTime(2026, 1);
      final a = makeTemplate(id: 'a', name: '美术', weekdays: [1]);
      final b = makeTemplate(id: 'b', name: '钢琴', weekdays: [1]);
      final lessons = ScheduleService.lessonsForTemplateInMonth(a, month);
      final preview = ScheduleService.generateBatchLessons(
        month: month,
        templates: [a, b],
        existing: [
          makeLesson(
              id: 'original',
              date: lessons.first.date,
              start: '16:00',
              end: '17:00')
        ],
        overrides: {
          lessons.first.id:
              lessons.first.copyWith(startTime: '16:30', endTime: '17:30')
        },
        removedIds: {lessons[1].id},
      );
      expect(preview.lessons.map((l) => l.templateId), ['b', 'b', 'a', 'a']);
      expect(preview.conflictCount, 3);
    });

    test('按模板星期铺满整月并跳过已删除模板', () {
      // 2026-01-01 是周四，周一=5/12/19/26 共4个
      final templates = [
        makeTemplate(id: 't1', name: '钢琴一对一', weekdays: const [1]),
        makeTemplate(id: 't2', name: '已删课程', weekdays: const [2], deletedAt: 1),
      ];
      final preview = ScheduleService.generateBatchLessons(
        month: DateTime(2026, 1),
        templates: templates,
        existing: const [],
      );
      expect(preview.lessons.length, 4);
      expect(preview.lessons.map((l) => l.date).toList(), [
        '2026-01-05',
        '2026-01-12',
        '2026-01-19',
        '2026-01-26',
      ]);
      expect(preview.deletedTemplateCount, 1);
      expect(preview.lessons.first.source, LessonSource.batch);
      expect(preview.lessons.first.durationMinutes, 60);
    });

    test('冲突可跳过或覆盖', () {
      final templates = [
        makeTemplate(id: 't1', name: '钢琴一对一', weekdays: const [1])
      ];
      final existing = [
        makeLesson(id: 'e1', date: '2026-01-05', start: '14:30', end: '15:30'),
      ];
      final skip = ScheduleService.generateBatchLessons(
        month: DateTime(2026, 1),
        templates: templates,
        existing: existing,
        conflictPolicy: ConflictPolicy.skip,
      );
      expect(skip.lessons.length, 3);
      expect(skip.conflictCount, 1);

      final overwrite = ScheduleService.generateBatchLessons(
        month: DateTime(2026, 1),
        templates: templates,
        existing: existing,
        conflictPolicy: ConflictPolicy.overwrite,
      );
      expect(overwrite.lessons.length, 4);
      expect(
          ScheduleService.conflictingExistingIds(existing, overwrite.lessons),
          ['e1']);
    });

    test('相同星期不同时段不算冲突', () {
      final a =
          makeLesson(id: 'a', date: '2026-01-05', start: '14:00', end: '15:00');
      final b =
          makeLesson(id: 'b', date: '2026-01-05', start: '15:00', end: '16:00');
      expect(ScheduleService.overlaps(a, b), false);
    });

    test('无效或零时长记录不应阻塞有效课程', () {
      final invalid = makeLesson(
        id: 'invalid',
        date: '2026-01-05',
        start: '25:00',
        end: '25:30',
      );
      final zeroLength = makeLesson(
        id: 'zero',
        date: '2026-01-05',
        start: '14:00',
        end: '14:00',
      );
      final valid = makeLesson(
        id: 'valid',
        date: '2026-01-05',
        start: '14:00',
        end: '15:00',
      );
      expect(ScheduleService.overlaps(invalid, valid), false);
      expect(ScheduleService.overlaps(zeroLength, valid), false);
    });

    test('指定日期模板仅在所选日期生成课程', () {
      final template = makeTemplate(
        id: 't3',
        name: '体验课',
        weekdays: const [1],
        repeatMode: TemplateRepeatMode.specificDates,
        specificDates: const ['2026-01-07', '2026-01-10', '2025-12-29'],
      );
      final preview = ScheduleService.generateBatchLessons(
        month: DateTime(2026, 1),
        templates: [template],
        existing: const [],
      );
      expect(preview.lessons.map((l) => l.date).toList(), [
        '2026-01-07',
        '2026-01-10',
      ]);
      expect(template.matchesDate(DateTime(2026, 1, 5)), false);
      expect(template.matchesDate(DateTime(2026, 1, 7)), true);
    });

    test('模板序列化兼容旧记录并保留日期设置', () {
      final dateTemplate = makeTemplate(
        id: 't4',
        name: '临时课',
        repeatMode: TemplateRepeatMode.specificDates,
        specificDates: const ['2026-01-07'],
      );
      final restored = CourseTemplate.fromMap(dateTemplate.toMap());
      expect(restored.repeatMode, TemplateRepeatMode.specificDates);
      expect(restored.specificDates, ['2026-01-07']);
      expect(restored.scheduleText, '1/7 周三');
      expect(restored.hasSchedule(), true);

      final legacy = Map<String, Object?>.from(dateTemplate.toMap())
        ..remove('repeat_mode')
        ..remove('specific_dates');
      final oldTemplate = CourseTemplate.fromMap(legacy);
      expect(oldTemplate.repeatMode, TemplateRepeatMode.weekly);
      expect(oldTemplate.specificDates, isEmpty);
    });
  });

  group('ScheduleService.copyLastMonthLessons', () {
    test('按星期几+时间平移并跳过已删除模板', () {
      // 2025-12-01 周一；2026-01 周一为 5/12/19/26
      final templates = [
        makeTemplate(id: 't1', name: '钢琴一对一', weekdays: const [1]),
        makeTemplate(id: 't2', name: '已删模板', weekdays: const [1], deletedAt: 1),
      ];
      final all = [
        makeLesson(id: 'l1', date: '2025-12-01', templateId: 't1'),
        makeLesson(
            id: 'l2', date: '2025-12-01', templateId: 't2', name: '已删模板'),
      ];
      final result = ScheduleService.copyLastMonthLessons(
        targetMonth: DateTime(2026, 1),
        allLessons: all,
        templates: templates,
      );
      expect(result.lessons.length, 4);
      expect(result.skippedTemplates, ['已删模板']);
      expect(
          result.lessons.every((l) => l.source == LessonSource.copyLastMonth),
          true);
    });

    test('指定日期模板不参与按星期平移复制', () {
      final templates = [
        makeTemplate(id: 't1', name: '钢琴一对一', weekdays: const [1]),
        makeTemplate(
          id: 't3',
          name: '体验课',
          repeatMode: TemplateRepeatMode.specificDates,
          specificDates: const ['2025-12-01'],
        ),
      ];
      final all = [
        makeLesson(id: 'l1', date: '2025-12-01', templateId: 't1'),
        makeLesson(id: 'l2', date: '2025-12-01', templateId: 't3', name: '体验课'),
      ];
      final result = ScheduleService.copyLastMonthLessons(
        targetMonth: DateTime(2026, 1),
        allLessons: all,
        templates: templates,
      );
      expect(result.lessons.length, 4);
      expect(result.skippedTemplates, ['体验课']);
    });
  });

  group('ScheduleService.computeStats', () {
    test('旧记录中同一学生重复出现时每节课只统计一次', () {
      final lesson =
          makeLesson(id: 'a', date: '2026-01-05', studentIds: ['s1', 's1']);
      final restored = Lesson.fromMap(lesson.toMap());
      expect(restored.studentIds, ['s1']);
      expect(ScheduleService.computeStats('2026-01', [lesson], []).byStudent,
          {'s1': 1});
    });

    test('取消课程保留记录但不计入上课课次', () {
      final students = [
        const Student(id: 's1', name: '林小雨', createdAt: 0, updatedAt: 0),
      ];
      final lessons = [
        makeLesson(id: 'a', date: '2026-01-05'),
        makeLesson(id: 'b', date: '2026-01-12', status: LessonStatus.cancelled),
      ];
      final stats = ScheduleService.computeStats('2026-01', lessons, students);
      expect(stats.totalSessions, 2);
      expect(stats.cancelledCount, 1);
      expect(stats.byCourse['钢琴一对一'], 1);
      expect(stats.byStudent['s1'], 1);
      expect(stats.studentCount, 1);
    });
  });

  group('分组', () {
    test('分组模型可新增/改名并序列化', () {
      final group = AppGroup.create(name: '钢琴班');
      expect(AppGroup.fromMap(group.toMap()).name, '钢琴班');
      final renamed = group.copyWith(name: '启蒙班');
      expect(renamed.id, group.id);
      expect(renamed.name, '启蒙班');
    });

    test('学生与模板通过 groupId 关联并兼容旧记录', () {
      final student = Student.create(name: '林小雨', groupId: 'g1');
      expect(Student.fromMap(student.toMap()).groupId, 'g1');
      expect(student.copyWith(clearGroupId: true).groupId, isNull);

      final template = makeTemplate(id: 't5', name: '素描班', groupId: 'g2');
      expect(CourseTemplate.fromMap(template.toMap()).groupId, 'g2');
      expect(template.copyWith(clearGroupId: true).groupId, isNull);

      final legacyStudent = Map<String, Object?>.from(student.toMap())
        ..remove('group_id')
        ..['group_name'] = '钢琴班';
      expect(Student.fromMap(legacyStudent).groupId, isNull);
    });

    test('分组筛选支持全部、指定分组与未分组', () {
      expect(matchesGroupFilter('g1', ''), true);
      expect(matchesGroupFilter('g1', 'g1'), true);
      expect(matchesGroupFilter('g1', 'g2'), false);
      expect(matchesGroupFilter(null, kUngroupedGroup), true);
      expect(matchesGroupFilter('g1', kUngroupedGroup), false);
    });
  });

  group('MiniXlsx', () {
    test('生成带正确 ZIP 头与工作表内容的 xlsx 字节', () {
      final bytes = MiniXlsx.build([
        ['日期', '课程'],
        ['2026-01-05', '钢琴一对一 & 素描'],
      ], sheetName: '排课记录');
      expect(bytes[0], 0x50); // P
      expect(bytes[1], 0x4B); // K
      final latin = latin1.decode(bytes);
      expect(latin.contains('&amp;'), true);
      expect(latin.contains('xl/worksheets/sheet1.xml'), true);
      final needle = utf8.encode('钢琴一对一');
      var found = false;
      for (var i = 0; i + needle.length <= bytes.length; i++) {
        var match = true;
        for (var j = 0; j < needle.length; j++) {
          if (bytes[i + j] != needle[j]) {
            match = false;
            break;
          }
        }
        if (match) {
          found = true;
          break;
        }
      }
      expect(found, true);
    });
  });
}
