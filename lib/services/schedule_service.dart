import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/utils/date_utils.dart';

enum ConflictPolicy { skip, overwrite }

enum CopyPolicy { overwrite, append }

class BatchPreview {
  final List<Lesson> lessons;
  final int conflictCount;
  final int deletedTemplateCount;

  const BatchPreview({
    required this.lessons,
    this.conflictCount = 0,
    this.deletedTemplateCount = 0,
  });
}

class CopyResult {
  final List<Lesson> lessons;
  final List<String> skippedTemplates;

  const CopyResult({required this.lessons, this.skippedTemplates = const []});
}

class LessonStats {
  final String month;
  final int totalSessions;
  final int cancelledCount;
  final int studentCount;
  final Map<String, int> byCourse;
  final Map<String, int> byStudent;
  final List<Lesson> lessons;
  final List<Student> students;

  const LessonStats({
    required this.month,
    required this.totalSessions,
    required this.cancelledCount,
    required this.studentCount,
    required this.byCourse,
    required this.byStudent,
    required this.lessons,
    required this.students,
  });
}

class ScheduleService {
  static bool overlaps(Lesson a, Lesson b) {
    if (a.date != b.date) return false;
    final aStart = DateUtilsX.timeToMinutes(a.startTime);
    final aEnd = DateUtilsX.timeToMinutes(a.endTime);
    final bStart = DateUtilsX.timeToMinutes(b.startTime);
    final bEnd = DateUtilsX.timeToMinutes(b.endTime);
    // Invalid or zero-length records should not block a valid lesson. Forms
    // reject these values, but old backups and manually edited databases may
    // still contain them.
    if (aStart < 0 || aEnd <= aStart || bStart < 0 || bEnd <= bStart) {
      return false;
    }
    return aStart < bEnd && aEnd > bStart;
  }

  static List<Lesson> lessonsForTemplateInMonth(
    CourseTemplate template,
    DateTime month,
  ) {
    if (template.isDeleted || !template.hasSchedule()) return const [];
    final monthKey = DateUtilsX.monthKey(month);
    final days = DateUtilsX.gridDays(month).where(
        (d) => DateUtilsX.monthKey(d) == monthKey && template.matchesDate(d));
    return days.map((d) {
      final dateKey = DateUtilsX.dateKey(d);
      return Lesson.create(
        id: 'batch_${template.id}_${dateKey}_${template.startTime}',
        date: dateKey,
        templateId: template.id,
        name: template.name,
        startTime: template.startTime,
        endTime: template.endTime,
        location: template.location,
        color: template.color,
        studentIds: template.defaultStudentIds,
        source: LessonSource.batch,
      );
    }).toList();
  }

  static BatchPreview generateBatchLessons({
    required DateTime month,
    required List<CourseTemplate> templates,
    required List<Lesson> existing,
    ConflictPolicy conflictPolicy = ConflictPolicy.skip,
    Map<String, Lesson> overrides = const {},
    Set<String> removedIds = const {},
  }) {
    final pool = List<Lesson>.from(existing);
    final generated = <Lesson>[];
    var conflicts = 0;
    var deletedCount = 0;

    for (final t in templates) {
      if (t.isDeleted) {
        deletedCount++;
        continue;
      }
      for (final original in lessonsForTemplateInMonth(t, month)) {
        if (removedIds.contains(original.id)) continue;
        final candidate = overrides[original.id] ?? original;
        final hasConflict = pool.any((e) => overlaps(e, candidate)) ||
            generated.any((g) => overlaps(g, candidate));
        if (hasConflict) {
          conflicts++;
          if (conflictPolicy == ConflictPolicy.skip) continue;
          pool.removeWhere((e) => overlaps(e, candidate));
          generated.removeWhere((g) => overlaps(g, candidate));
        }
        generated.add(candidate);
      }
    }

    generated.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.startTime.compareTo(b.startTime);
    });
    return BatchPreview(
      lessons: generated,
      conflictCount: conflicts,
      deletedTemplateCount: deletedCount,
    );
  }

  static List<String> conflictingExistingIds(
    List<Lesson> existing,
    List<Lesson> generated,
  ) {
    final ids = <String>{};
    for (final e in existing) {
      if (generated.any((g) => overlaps(e, g))) ids.add(e.id);
    }
    return ids.toList();
  }

  static CopyResult copyLastMonthLessons({
    required DateTime targetMonth,
    required List<Lesson> allLessons,
    required List<CourseTemplate> templates,
  }) {
    final targetKey = DateUtilsX.monthKey(targetMonth);
    final sourceMonth =
        DateUtilsX.addMonths(DateUtilsX.monthOf(targetMonth), -1);
    final sourceKey = DateUtilsX.monthKey(sourceMonth);
    final sourceLessons = allLessons
        .where((l) =>
            DateUtilsX.monthKey(DateUtilsX.parseDate(l.date)) == sourceKey)
        .toList();
    final templateMap = {for (final t in templates) t.id: t};
    final targetDays = DateUtilsX.gridDays(targetMonth)
        .where((d) => DateUtilsX.monthKey(d) == targetKey)
        .toList();

    final skipped = <String>[];
    final result = <Lesson>[];

    for (final src in sourceLessons) {
      if (src.templateId != null) {
        final template = templateMap[src.templateId];
        if (template == null || template.isDeleted || template.isDateBased) {
          if (!skipped.contains(src.name)) skipped.add(src.name);
          continue;
        }
      }
      final weekday = DateUtilsX.parseDate(src.date).weekday;
      for (final d in targetDays.where((day) => day.weekday == weekday)) {
        final date = DateUtilsX.dateKey(d);
        final duplicated = result.any((r) =>
            r.date == date &&
            r.startTime == src.startTime &&
            r.name == src.name);
        if (duplicated) continue;
        result.add(Lesson.create(
          id: 'copy_${src.id}_$date',
          date: date,
          templateId: src.templateId,
          name: src.name,
          startTime: src.startTime,
          endTime: src.endTime,
          location: src.location,
          color: src.color,
          studentIds: src.studentIds,
          source: LessonSource.copyLastMonth,
        ));
      }
    }

    result.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.startTime.compareTo(b.startTime);
    });
    return CopyResult(lessons: result, skippedTemplates: skipped);
  }

  static LessonStats computeStats(
    String month,
    List<Lesson> allLessons,
    List<Student> students,
  ) {
    final monthLessons = allLessons
        .where(
            (l) => DateUtilsX.monthKey(DateUtilsX.parseDate(l.date)) == month)
        .toList();
    final active = monthLessons.where((l) => !l.isCancelled).toList();
    final courseCounts = <String, int>{};
    final studentCounts = <String, int>{};
    for (final l in active) {
      courseCounts[l.name] = (courseCounts[l.name] ?? 0) + 1;
      for (final sid in l.studentIds.toSet()) {
        studentCounts[sid] = (studentCounts[sid] ?? 0) + 1;
      }
    }
    final sortedCourses = Map.fromEntries(courseCounts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      }));
    final sortedStudents = Map.fromEntries(studentCounts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      }));
    return LessonStats(
      month: month,
      totalSessions: monthLessons.length,
      cancelledCount: monthLessons.length - active.length,
      studentCount: sortedStudents.length,
      byCourse: sortedCourses,
      byStudent: sortedStudents,
      lessons: monthLessons,
      students: students,
    );
  }
}
