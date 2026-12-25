import 'package:paike_assistant/data/app_database.dart';
import 'package:paike_assistant/data/seed_data.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:sqflite/sqflite.dart';

class AppRepository {
  final AppDatabase _db;

  AppRepository([AppDatabase? db]) : _db = db ?? AppDatabase.instance;

  Future<void> seedIfEmpty() async {
    final db = await _db.database;
    final studentCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM students')) ?? 0;
    final templateCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM templates')) ?? 0;
    if (studentCount > 0 || templateCount > 0) return;

    final students = SeedData.students();
    final templates = SeedData.templates(students);
    for (final s in students) {
      await saveStudent(s);
    }
    for (final t in templates) {
      await saveTemplate(t);
    }
    final sample = templates.first;
    await saveLesson(Lesson.create(
      date: DateUtilsX.dateKey(DateTime.now()),
      templateId: sample.id,
      name: sample.name,
      startTime: sample.startTime,
      endTime: sample.endTime,
      location: sample.location,
      color: sample.color,
      studentIds: sample.defaultStudentIds,
    ));
  }

  // ---------- Students ----------
  Future<List<Student>> getStudents({bool includeDeleted = false}) async {
    final db = await _db.database;
    final rows = await db.query(
      'students',
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<Student?> getStudent(String id) async {
    final db = await _db.database;
    final rows = await db.query('students', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Student.fromMap(rows.first);
  }

  Future<void> saveStudent(Student s) async {
    final db = await _db.database;
    await db.insert('students', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteStudent(String id) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'students',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------- Templates ----------
  Future<List<CourseTemplate>> getTemplates({bool includeDeleted = false}) async {
    final db = await _db.database;
    final rows = await db.query(
      'templates',
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(CourseTemplate.fromMap).toList();
  }

  Future<CourseTemplate?> getTemplate(String id) async {
    final db = await _db.database;
    final rows = await db.query('templates', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : CourseTemplate.fromMap(rows.first);
  }

  Future<void> saveTemplate(CourseTemplate t) async {
    final db = await _db.database;
    await db.insert('templates', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteTemplate(String id) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'templates',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------- Lessons ----------
  Future<List<Lesson>> getLessons(String month) async {
    final db = await _db.database;
    final rows = await db.query(
      'lessons',
      where: 'date LIKE ?',
      whereArgs: ['$month-%'],
      orderBy: 'date ASC, start_time ASC',
    );
    return rows.map(Lesson.fromMap).toList();
  }

  Future<List<Lesson>> getLessonsForDate(String date) async {
    final db = await _db.database;
    final rows = await db.query(
      'lessons',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'start_time ASC',
    );
    return rows.map(Lesson.fromMap).toList();
  }

  Future<List<Lesson>> getAllLessons() async {
    final db = await _db.database;
    final rows = await db.query('lessons', orderBy: 'date ASC, start_time ASC');
    return rows.map(Lesson.fromMap).toList();
  }

  Future<Lesson?> getLesson(String id) async {
    final db = await _db.database;
    final rows = await db.query('lessons', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Lesson.fromMap(rows.first);
  }

  Future<void> saveLesson(Lesson l) async {
    final db = await _db.database;
    await db.insert('lessons', l.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveLessons(List<Lesson> lessons) async {
    if (lessons.isEmpty) return;
    final db = await _db.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final l in lessons) {
        batch.insert('lessons', l.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deleteLesson(String id) async {
    final db = await _db.database;
    await db.delete('lessons', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteLessonsByIds(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in ids) {
        batch.delete('lessons', where: 'id = ?', whereArgs: [id]);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> commitBatch({
    required String month,
    required List<Lesson> generated,
    required ConflictPolicy policy,
  }) async {
    if (policy == ConflictPolicy.overwrite) {
      final existing = await getLessons(month);
      final ids = ScheduleService.conflictingExistingIds(existing, generated);
      await deleteLessonsByIds(ids);
    }
    await saveLessons(generated);
  }

  Future<void> commitCopy({
    required String month,
    required List<Lesson> copied,
    required CopyPolicy policy,
  }) async {
    if (policy == CopyPolicy.overwrite) {
      await dbDeleteMonth(month);
    }
    await saveLessons(copied);
  }

  Future<void> dbDeleteMonth(String month) async {
    final db = await _db.database;
    await db.delete('lessons', where: 'date LIKE ?', whereArgs: ['$month-%']);
  }

  Future<void> syncTemplateToMonth({
    required CourseTemplate template,
    required String month,
  }) async {
    final monthLessons = await getLessons(month);
    for (final l in monthLessons) {
      if (l.templateId != template.id) continue;
      await saveLesson(l.copyWith(
        name: template.name,
        startTime: template.startTime,
        endTime: template.endTime,
        location: template.location,
        color: template.color,
      ));
    }
  }

  Future<void> deleteTemplateAndMonthLessons({
    required String templateId,
    required String month,
  }) async {
    final monthLessons = await getLessons(month);
    final ids = monthLessons.where((l) => l.templateId == templateId).map((l) => l.id).toList();
    await deleteLessonsByIds(ids);
    await softDeleteTemplate(templateId);
  }

  // ---------- Backup ----------
  Future<Map<String, Object?>> exportSnapshot() async {
    final db = await _db.database;
    return {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'students': await db.query('students'),
      'templates': await db.query('templates'),
      'lessons': await db.query('lessons'),
    };
  }

  Future<void> restoreSnapshot(Map<String, Object?> snapshot) async {
    final students = (snapshot['students'] as List<dynamic>? ?? [])
        .map((e) => Student.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final templates = (snapshot['templates'] as List<dynamic>? ?? [])
        .map((e) => CourseTemplate.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final lessons = (snapshot['lessons'] as List<dynamic>? ?? [])
        .map((e) => Lesson.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();

    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('lessons');
      await txn.delete('templates');
      await txn.delete('students');
      final batch = txn.batch();
      for (final s in students) {
        batch.insert('students', s.toMap());
      }
      for (final t in templates) {
        batch.insert('templates', t.toMap());
      }
      for (final l in lessons) {
        batch.insert('lessons', l.toMap());
      }
      await batch.commit(noResult: true);
    });
  }
}
