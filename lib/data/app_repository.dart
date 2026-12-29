import 'package:paike_assistant/data/app_database.dart';
import 'package:paike_assistant/data/seed_data.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/countdown_event.dart';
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
    final studentCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM students')) ??
        0;
    final templateCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM templates')) ??
        0;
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

  // ---------- Groups ----------
  Future<List<AppGroup>> getGroups() async {
    final db = await _db.database;
    final rows = await db.query('groups', orderBy: 'created_at ASC');
    return rows.map(AppGroup.fromMap).toList();
  }

  Future<void> saveGroup(AppGroup g) async {
    final db = await _db.database;
    await db.insert('groups', g.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> renameGroup(String id, String name) async {
    final db = await _db.database;
    await db.update(
      'groups',
      {
        'name': name.trim(),
        'updated_at': DateTime.now().millisecondsSinceEpoch
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteGroup(String id) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update('students', {'group_id': null, 'updated_at': now},
          where: 'group_id = ?', whereArgs: [id]);
      await txn.update('templates', {'group_id': null, 'updated_at': now},
          where: 'group_id = ?', whereArgs: [id]);
      await txn.delete('groups', where: 'id = ?', whereArgs: [id]);
    });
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
    final rows =
        await db.query('students', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Student.fromMap(rows.first);
  }

  Future<void> saveStudent(Student s) async {
    final db = await _db.database;
    await db.insert('students', s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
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
  Future<List<CourseTemplate>> getTemplates(
      {bool includeDeleted = false}) async {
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
    final rows =
        await db.query('templates', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : CourseTemplate.fromMap(rows.first);
  }

  Future<void> saveTemplate(CourseTemplate t) async {
    final db = await _db.database;
    await db.insert('templates', t.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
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
    final rows =
        await db.query('lessons', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Lesson.fromMap(rows.first);
  }

  Future<void> saveLesson(Lesson l) async {
    final db = await _db.database;
    await db.insert('lessons', l.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveLessons(List<Lesson> lessons) async {
    if (lessons.isEmpty) return;
    final db = await _db.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final l in lessons) {
        batch.insert('lessons', l.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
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
    if (generated.isEmpty) return;
    final db = await _db.database;
    await db.transaction((txn) async {
      if (policy == ConflictPolicy.overwrite) {
        final rows = await txn.query(
          'lessons',
          where: 'date LIKE ?',
          whereArgs: ['$month-%'],
        );
        final existing = rows.map(Lesson.fromMap).toList();
        final ids = ScheduleService.conflictingExistingIds(existing, generated);
        for (final id in ids) {
          await txn.delete('lessons', where: 'id = ?', whereArgs: [id]);
        }
      }
      final batch = txn.batch();
      for (final lesson in generated) {
        batch.insert(
          'lessons',
          lesson.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> commitCopy({
    required String month,
    required List<Lesson> copied,
    required CopyPolicy policy,
  }) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      if (policy == CopyPolicy.overwrite) {
        await txn
            .delete('lessons', where: 'date LIKE ?', whereArgs: ['$month-%']);
      }
      if (copied.isEmpty) return;
      final batch = txn.batch();
      for (final lesson in copied) {
        batch.insert(
          'lessons',
          lesson.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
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
    final expected = ScheduleService.lessonsForTemplateInMonth(
      template,
      DateUtilsX.parseDate('$month-01'),
    );
    final expectedDates = expected.map((e) => e.date).toSet();
    final staleIds = monthLessons
        .where((l) =>
            l.templateId == template.id && !expectedDates.contains(l.date))
        .map((l) => l.id)
        .toList();
    final remaining =
        monthLessons.where((l) => !staleIds.contains(l.id)).toList();
    final db = await _db.database;

    await db.transaction((txn) async {
      for (final id in staleIds) {
        await txn.delete('lessons', where: 'id = ?', whereArgs: [id]);
      }

      for (final candidate in expected) {
        Lesson? existing;
        for (final l in remaining) {
          if (l.templateId == template.id && l.date == candidate.date) {
            existing = l;
            break;
          }
        }

        if (existing != null) {
          // Keep the existing lesson when the edited template would overlap a
          // different lesson. Updating it unconditionally used to create a
          // conflict that batch scheduling itself would have rejected.
          final conflicts = remaining.any(
            (l) =>
                l.id != existing!.id && ScheduleService.overlaps(l, candidate),
          );
          if (conflicts) continue;
          final updated = existing.copyWith(
            name: template.name,
            startTime: template.startTime,
            endTime: template.endTime,
            location: template.location,
            color: template.color,
            studentIds: template.defaultStudentIds,
          );
          await txn.update(
            'lessons',
            updated.toMap(),
            where: 'id = ?',
            whereArgs: [updated.id],
          );
        } else if (!remaining
            .any((l) => ScheduleService.overlaps(l, candidate))) {
          await txn.insert(
            'lessons',
            candidate.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          remaining.add(candidate);
        }
      }
    });
  }

  Future<void> deleteTemplateAndMonthLessons({
    required String templateId,
    required String month,
  }) async {
    final monthLessons = await getLessons(month);
    final ids = monthLessons
        .where((l) => l.templateId == templateId)
        .map((l) => l.id)
        .toList();
    await deleteLessonsByIds(ids);
    await softDeleteTemplate(templateId);
  }

  // ---------- Countdowns ----------
  Future<List<CountdownEvent>> getCountdowns() async {
    final db = await _db.database;
    final rows = await db.query('countdowns', orderBy: 'target_date ASC, target_time ASC');
    return rows.map(CountdownEvent.fromMap).toList();
  }

  Future<void> saveCountdown(CountdownEvent event) async {
    final db = await _db.database;
    await db.insert('countdowns', event.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCountdown(String id) async {
    final db = await _db.database;
    await db.delete('countdowns', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Backup ----------
  Future<Map<String, Object?>> exportSnapshot() async {
    final db = await _db.database;
    return {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'groups': await db.query('groups'),
      'students': await db.query('students'),
      'templates': await db.query('templates'),
      'lessons': await db.query('lessons'),
      'countdowns': await db.query('countdowns'),
    };
  }

  Future<void> restoreSnapshot(Map<String, Object?> snapshot) async {
    final groups = (snapshot['groups'] as List<dynamic>? ?? [])
        .map((e) => AppGroup.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final students = (snapshot['students'] as List<dynamic>? ?? [])
        .map((e) => Map<String, Object?>.from(e as Map))
        .toList();
    final templates = (snapshot['templates'] as List<dynamic>? ?? [])
        .map((e) => Map<String, Object?>.from(e as Map))
        .toList();
    final lessons = (snapshot['lessons'] as List<dynamic>? ?? [])
        .map((e) => Lesson.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();

    // 兼容按 group_name 存分组的旧备份
    if (snapshot['groups'] == null) {
      final legacyNames = <String>{
        for (final row in [...students, ...templates])
          if ((row['group_name'] as String?)?.trim().isNotEmpty ?? false)
            row['group_name'] as String,
      };
      final idByName = <String, String>{};
      for (final name in legacyNames) {
        final g = AppGroup.create(name: name);
        groups.add(g);
        idByName[name] = g.id;
      }
      for (final row in [...students, ...templates]) {
        final legacyName = row['group_name'] as String?;
        if (row['group_id'] == null &&
            legacyName != null &&
            idByName.containsKey(legacyName)) {
          row['group_id'] = idByName[legacyName];
        }
      }
    }

    // 清理已废弃的列，避免旧备份插入新表时报错
    for (final row in [...students, ...templates]) {
      row.remove('group_name');
    }

    final countdowns = (snapshot['countdowns'] as List<dynamic>? ?? [])
        .map((e) => CountdownEvent.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    final restoreCountdowns = snapshot.containsKey('countdowns');

    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('lessons');
      await txn.delete('templates');
      await txn.delete('students');
      await txn.delete('groups');
      if (restoreCountdowns) await txn.delete('countdowns');
      final batch = txn.batch();
      for (final g in groups) {
        batch.insert('groups', g.toMap());
      }
      for (final s in students) {
        batch.insert('students', s);
      }
      for (final t in templates) {
        batch.insert('templates', t);
      }
      for (final l in lessons) {
        batch.insert('lessons', l.toMap());
      }
      if (restoreCountdowns) {
        for (final c in countdowns) {
          batch.insert('countdowns', c.toMap());
        }
      }
      await batch.commit(noResult: true);
    });
  }
}
