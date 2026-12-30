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
import 'package:uuid/uuid.dart';

class AppRepository {
  final AppDatabase _db;

  AppRepository([AppDatabase? db]) : _db = db ?? AppDatabase.instance;

  Future<void> seedIfEmpty() async {
    final db = await _db.database;
    await db.transaction((txn) async {
      // 仅有手工排课或分组的备份也属于已有数据。
      final existing = await txn.rawQuery('''
        SELECT 1 FROM students UNION ALL SELECT 1 FROM templates
        UNION ALL SELECT 1 FROM lessons UNION ALL SELECT 1 FROM groups LIMIT 1
      ''');
      if (existing.isNotEmpty) return;

      final students = SeedData.students();
      final templates = SeedData.templates(students);
      for (final student in students) {
        await txn.insert('students', student.toMap());
      }
      for (final template in templates) {
        await txn.insert('templates', template.toMap());
      }
      final sample = templates.first;
      final lesson = Lesson.create(
        date: DateUtilsX.dateKey(DateTime.now()),
        templateId: sample.id,
        name: sample.name,
        startTime: sample.startTime,
        endTime: sample.endTime,
        location: sample.location,
        color: sample.color,
        studentIds: sample.defaultStudentIds,
      );
      await txn.insert('lessons', lesson.toMap());
    });
  }

  // ---------- Groups ----------
  Future<List<AppGroup>> getGroups() async {
    final db = await _db.database;
    final rows = await db.query('groups', orderBy: 'created_at ASC');
    return rows.map(AppGroup.fromMap).toList();
  }

  Future<void> saveGroup(AppGroup g) async {
    final db = await _db.database;
    // name 有唯一约束，REPLACE 会删除已有同名分组，使关联的 group_id 失效。
    await db.insert('groups', g.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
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
    // 软删除保留历史课表中的学生，但新排课不应再把该学生带入默认名单。
    final removed = await _deletedStudentIds(db);
    return rows.map((row) {
      final t = CourseTemplate.fromMap(row);
      t.defaultStudentIds.removeWhere(removed.contains);
      return t;
    }).toList();
  }

  static Future<Set<String>> _deletedStudentIds(DatabaseExecutor db) async {
    final rows = await db.query('students',
        columns: ['id'], where: 'deleted_at IS NOT NULL');
    return rows.map((row) => row['id'] as String).toSet();
  }

  Future<CourseTemplate?> getTemplate(String id) async {
    final db = await _db.database;
    final rows =
        await db.query('templates', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final t = CourseTemplate.fromMap(rows.first);
    final removed = await _deletedStudentIds(db);
    t.defaultStudentIds.removeWhere(removed.contains);
    return t;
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

  Future<int> commitBatch({
    required String month,
    required List<Lesson> generated,
    required ConflictPolicy policy,
  }) async {
    if (generated.isEmpty) return 0;
    _checkTargetMonth(month, generated);
    final db = await _db.database;
    return db.transaction((txn) async {
      final rows = await txn
          .query('lessons', where: 'date LIKE ?', whereArgs: ['$month-%']);
      final existing = rows.map(Lesson.fromMap).toList();
      final batch = txn.batch();
      if (policy == ConflictPolicy.overwrite) {
        final ids = ScheduleService.conflictingExistingIds(existing, generated);
        for (final id in ids) {
          batch.delete('lessons', where: 'id = ?', whereArgs: [id]);
        }
      }
      var inserted = 0;
      for (final lesson in generated) {
        if (policy == ConflictPolicy.skip &&
            existing.any((l) => ScheduleService.overlaps(l, lesson))) {
          continue;
        }
        // 预览 ID 由模板、日期和时间决定。曾经生成的课程可能已经被移走。
        batch.insert('lessons', _newLessonRow(lesson));
        inserted++;
      }
      await batch.commit(noResult: true);
      return inserted;
    });
  }

  static Map<String, Object?> _newLessonRow(Lesson lesson) =>
      lesson.toMap()..['id'] = const Uuid().v4();

  static void _checkTargetMonth(String month, List<Lesson> lessons) {
    if (!DateUtilsX.isValidDate('$month-01') ||
        lessons.any((l) =>
            !l.date.startsWith('$month-') || !DateUtilsX.isValidDate(l.date))) {
      throw ArgumentError('课程日期与目标月份不符');
    }
  }

  Future<int> commitCopy({
    required String month,
    required List<Lesson> copied,
    required CopyPolicy policy,
  }) async {
    if (copied.isEmpty) return 0;
    _checkTargetMonth(month, copied);
    final db = await _db.database;
    return db.transaction((txn) async {
      if (policy == CopyPolicy.overwrite) {
        await txn
            .delete('lessons', where: 'date LIKE ?', whereArgs: ['$month-%']);
      }
      // 复制 ID 用于重复追加时去重。已调到其他月份的课程也不能被替换。
      final ids = (await txn.query('lessons', columns: ['id']))
          .map((row) => row['id'] as String)
          .toSet();
      final removed = await _deletedStudentIds(txn);
      final batch = txn.batch();
      var inserted = 0;
      for (final lesson in copied) {
        final duplicate = !ids.add(lesson.id);
        if (duplicate && policy == CopyPolicy.append) continue;
        final active = lesson.copyWith(
          studentIds:
              lesson.studentIds.where((id) => !removed.contains(id)).toList(),
        );
        batch.insert(
            'lessons', duplicate ? _newLessonRow(active) : active.toMap());
        inserted++;
      }
      await batch.commit(noResult: true);
      return inserted;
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
    if (!DateUtilsX.isValidDate('$month-01') ||
        template.durationMinutes <= 0 ||
        template.isDeleted ||
        !template.hasSchedule()) {
      throw ArgumentError('模板或同步月份无效');
    }
    final expected = ScheduleService.lessonsForTemplateInMonth(
      template,
      DateUtilsX.parseDate('$month-01'),
    );
    final expectedDates = expected.map((e) => e.date).toSet();
    bool generatedFromTemplate(Lesson lesson) =>
        lesson.templateId == template.id &&
        lesson.source != LessonSource.manual;
    final db = await _db.database;

    await db.transaction((txn) async {
      await txn.insert('templates', template.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      final rows = await txn
          .query('lessons', where: 'date LIKE ?', whereArgs: ['$month-%']);
      final remaining = <Lesson>[];
      for (final lesson in rows.map(Lesson.fromMap)) {
        if (generatedFromTemplate(lesson) &&
            !lesson.isCancelled &&
            !expectedDates.contains(lesson.date)) {
          await txn.delete('lessons', where: 'id = ?', whereArgs: [lesson.id]);
        } else {
          remaining.add(lesson);
        }
      }

      for (final candidate in expected) {
        Lesson? existing;
        for (final l in remaining) {
          if (generatedFromTemplate(l) && l.date == candidate.date) {
            existing = l;
            break;
          }
        }

        if (existing != null) {
          if (existing.isCancelled) continue;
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
          await txn.insert('lessons', _newLessonRow(candidate));
          remaining.add(candidate);
        }
      }
    });
  }

  Future<void> deleteTemplateAndMonthLessons({
    required String templateId,
    required String month,
  }) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete('lessons',
          where: 'template_id = ? AND date LIKE ?',
          whereArgs: [templateId, '$month-%']);
      await txn.update('templates', {'deleted_at': now, 'updated_at': now},
          where: 'id = ?', whereArgs: [templateId]);
    });
  }

  // ---------- Countdowns ----------
  Future<List<CountdownEvent>> getCountdowns() async {
    final db = await _db.database;
    final rows = await db.query('countdowns',
        orderBy: 'target_date ASC, target_time ASC');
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
    return db.transaction((txn) async => {
          'version': 1,
          'exported_at': DateTime.now().toIso8601String(),
          'groups': await txn.query('groups'),
          'students': await txn.query('students'),
          'templates': await txn.query('templates'),
          'lessons': await txn.query('lessons'),
          'countdowns': await txn.query('countdowns'),
        });
  }

  Future<void> restoreSnapshot(Map<String, Object?> snapshot) async {
    if (snapshot['version'] != 1) {
      throw const FormatException('备份格式或版本不支持');
    }
    // 初版备份没有分组和倒计时。显式的 null 或缺失的核心表不能视为空表。
    List<Map<String, Object?>> rows(String key, {bool optional = false}) {
      if (optional && !snapshot.containsKey(key)) return [];
      final data = snapshot[key];
      if (data is! List) throw FormatException('备份数据无效：$key');
      return data.map((row) {
        if (row is! Map || row['id'] is! String || row['id'] == '') {
          throw FormatException('备份记录无效：$key');
        }
        return Map<String, Object?>.from(row);
      }).toList();
    }

    final groups =
        rows('groups', optional: true).map(AppGroup.fromMap).toList();
    final students = rows('students');
    final templates = rows('templates');
    final lessons = rows('lessons').map(Lesson.fromMap).toList();
    final countdowns =
        rows('countdowns', optional: true).map(CountdownEvent.fromMap).toList();
    final restoreCountdowns = snapshot.containsKey('countdowns');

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

    // 在替换数据前按实际读取路径解析 JSON 列，防止恢复后页面无法打开。
    final studentModels = students.map(Student.fromMap).toList();
    final templateModels = templates.map(CourseTemplate.fromMap).toList();
    final colorPattern = RegExp(r'^#?(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');
    for (final t in templateModels) {
      if (t.weekdays.any((w) => w < 1 || w > 7) ||
          t.specificDates.any((d) => !DateUtilsX.isValidDate(d)) ||
          t.durationMinutes <= 0 ||
          !colorPattern.hasMatch(t.color)) {
        throw const FormatException('课程模板数据无效');
      }
    }
    for (final l in lessons) {
      if (!DateUtilsX.isValidDate(l.date) ||
          l.durationMinutes <= 0 ||
          !colorPattern.hasMatch(l.color)) {
        throw const FormatException('排课数据无效');
      }
    }
    for (final c in countdowns) {
      if (!DateUtilsX.isValidDate(c.targetDate) ||
          (c.targetTime.isNotEmpty && !DateUtilsX.isValidTime(c.targetTime)) ||
          !colorPattern.hasMatch(c.color)) {
        throw const FormatException('倒计时数据无效');
      }
    }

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
      for (final s in studentModels) {
        batch.insert('students', s.toMap());
      }
      for (final t in templateModels) {
        batch.insert('templates', t.toMap());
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
