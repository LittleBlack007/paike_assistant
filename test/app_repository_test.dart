import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/data/app_database.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final repo = AppRepository();
  final template = CourseTemplate.create(
    name: '钢琴',
    repeatMode: TemplateRepeatMode.specificDates,
    specificDates: ['2027-01-04'],
    startTime: '09:00',
    endTime: '10:00',
    color: '#4F6EF7',
  );
  final generated = ScheduleService.lessonsForTemplateInMonth(
    template,
    DateTime(2027, 1),
  ).single;
  final manual = Lesson.create(
    date: generated.date,
    name: '临时加课',
    templateId: template.id,
    startTime: '12:00',
    endTime: '13:00',
    color: '#4F6EF7',
  );

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('paike_test_');
    await databaseFactory.setDatabasesPath(dir.path);
    addTearDown(() async {
      await AppDatabase.instance.close();
      await dir.delete(recursive: true);
    });
    await repo.saveLesson(manual);
  });

  test('上月无可复制课程时覆盖不清空当月', () async {
    await repo.commitCopy(
        month: '2027-01', copied: [], policy: CopyPolicy.overwrite);
    expect(await repo.getLesson(manual.id), isNotNull);
  });

  test('恢复只有手工排课的备份后重启不应重新插入示例数据', () async {
    await repo.restoreSnapshot(await repo.exportSnapshot());
    await repo.seedIfEmpty();
    expect((await repo.getAllLessons()).single.id, manual.id);
    expect(await repo.getStudents(), isEmpty);
    expect(await repo.getTemplates(), isEmpty);
  });

  test('同名分组重复提交不替换原分组和学生关联', () async {
    final group = AppGroup.create(name: '一班');
    await repo.saveGroup(group);
    await repo.saveStudent(Student.create(name: '小雨', groupId: group.id));
    await repo.saveGroup(AppGroup.create(name: group.name));
    expect((await repo.getGroups()).single.id,
        (await repo.getStudents()).single.groupId);
  });

  test('第一次并发初始化只插入一套示例数据', () async {
    await repo.deleteLesson(manual.id);
    await Future.wait([repo.seedIfEmpty(), repo.seedIfEmpty()]);
    expect(await repo.getStudents(), hasLength(1));
    expect(await repo.getTemplates(), hasLength(1));
    expect(await repo.getAllLessons(), hasLength(1));
  });

  test('整月覆盖仅替换目标月份，重复追加按实际写入计数', () async {
    final source =
        generated.copyWith(date: '2026-12-07', clearTemplateId: true);
    await repo.saveLesson(source);
    final copied = ScheduleService.copyLastMonthLessons(
      targetMonth: DateTime(2027, 1),
      allLessons: await repo.getAllLessons(),
      templates: [],
    ).lessons;
    expect(
        await repo.commitCopy(
            month: '2027-01', copied: copied, policy: CopyPolicy.overwrite),
        4);
    expect(await repo.getLesson(manual.id), isNull);
    expect(await repo.getLesson(source.id), isNotNull);
    expect(
        await repo.commitCopy(
            month: '2027-01', copied: copied, policy: CopyPolicy.append),
        0);
    expect(await repo.getLessons('2027-01'), hasLength(4));
  });

  test('覆盖途中写入失败时复制和批量生成均回滚', () async {
    final db = await AppDatabase.instance.database;
    await db.execute(
        "CREATE TRIGGER fail_insert BEFORE INSERT ON lessons BEGIN SELECT RAISE(ABORT, 'failed'); END");
    final conflict = generated.copyWith(
        startTime: manual.startTime, endTime: manual.endTime);
    await expectLater(
        repo.commitCopy(
            month: '2027-01', copied: [conflict], policy: CopyPolicy.overwrite),
        throwsA(isA<DatabaseException>()));
    expect(await repo.getLesson(manual.id), isNotNull);
    await expectLater(
        repo.commitBatch(
            month: '2027-01',
            generated: [conflict],
            policy: ConflictPolicy.overwrite),
        throwsA(isA<DatabaseException>()));
    expect(await repo.getLesson(manual.id), isNotNull);
  });

  test('同步排课失败时模板修改和删除过期排课一并回滚', () async {
    await repo.saveTemplate(template);
    await repo.saveLesson(generated);
    final db = await AppDatabase.instance.database;
    await db.execute(
        "CREATE TRIGGER fail_sync BEFORE INSERT ON lessons BEGIN SELECT RAISE(ABORT, 'failed'); END");
    await expectLater(
        repo.syncTemplateToMonth(
          template:
              template.copyWith(name: '改名', specificDates: ['2027-01-05']),
          month: '2027-01',
        ),
        throwsA(isA<DatabaseException>()));
    expect((await repo.getTemplate(template.id))?.name, template.name);
    expect(await repo.getLesson(generated.id), isNotNull);
  });

  test('删除学生后新模板排课和复制不再带入该学生，历史课表保留', () async {
    final student = Student.create(name: '小雨');
    await repo.saveStudent(student);
    await repo.saveTemplate(template.copyWith(defaultStudentIds: [student.id]));
    await repo.saveLesson(manual.copyWith(studentIds: [student.id]));
    await repo.softDeleteStudent(student.id);
    expect((await repo.getTemplates()).single.defaultStudentIds, isEmpty);
    expect((await repo.getTemplate(template.id))?.defaultStudentIds, isEmpty);
    await repo.commitCopy(
        month: '2027-01',
        copied: [
          generated.copyWith(studentIds: [student.id])
        ],
        policy: CopyPolicy.append);
    expect((await repo.getLesson(generated.id))?.studentIds, isEmpty);
    expect((await repo.getLesson(manual.id))?.studentIds, [student.id]);
  });

  test('同步模板不抹除已取消的课程及其历史信息', () async {
    await repo.saveLesson(generated.copyWith(status: LessonStatus.cancelled));
    await repo.syncTemplateToMonth(
        template: template.copyWith(name: '新名称'), month: '2027-01');
    expect((await repo.getLesson(generated.id))?.name, generated.name);
    await repo.syncTemplateToMonth(
        template: template.copyWith(specificDates: ['2027-01-05']),
        month: '2027-01');
    expect((await repo.getLesson(generated.id))?.isCancelled, isTrue);
  });

  test('恢复时唯一键冲突也会回滚原有数据', () async {
    final snapshot = await repo.exportSnapshot();
    final row = generated.toMap();
    await expectLater(
        repo.restoreSnapshot({
          ...snapshot,
          'lessons': [row, row]
        }),
        throwsA(isA<DatabaseException>()));
    expect((await repo.getAllLessons()).single.id, manual.id);
    expect(await repo.getCountdowns(), isNotEmpty);
  });

  test('再次追加保留已经改过时间的复制课程', () async {
    final copied = Lesson.create(
      date: generated.date,
      name: '上月钢琴',
      startTime: '08:00',
      endTime: '09:00',
      color: '#4F6EF7',
      source: LessonSource.copyLastMonth,
    );
    await repo.saveLesson(copied.copyWith(startTime: '08:30'));
    await repo.commitCopy(
        month: '2027-01', copied: [copied], policy: CopyPolicy.append);
    expect((await repo.getLesson(copied.id))!.startTime, '08:30');
  });

  test('跳过冲突会在提交时重新检查预览中调整的时段', () async {
    await repo.commitBatch(
      month: '2027-01',
      generated: [generated.copyWith(startTime: '12:30', endTime: '13:30')],
      policy: ConflictPolicy.skip,
    );
    expect((await repo.getAllLessons()).map((l) => l.id), [manual.id]);
  });

  test('重新生成不能覆盖已移动到其他月份的同 ID 课程', () async {
    await repo.saveLesson(generated.copyWith(date: '2027-02-01'));
    await repo.commitBatch(
        month: '2027-01',
        generated: [generated],
        policy: ConflictPolicy.overwrite);
    expect(await repo.getLessons('2027-02'), hasLength(1));
    expect(await repo.getLessons('2027-01'), hasLength(2));
  });

  test('同步模板时保留单独录入的课程', () async {
    await repo.syncTemplateToMonth(
        template: template.copyWith(specificDates: ['2027-01-05']),
        month: '2027-01');
    expect((await repo.getLesson(manual.id))?.name, manual.name);
    expect(await repo.getLessons('2027-01'), hasLength(2));
  });

  test('无效或残缺备份不能清除已有数据', () async {
    final snapshot = await repo.exportSnapshot();
    for (final invalid in <Map<String, Object?>>[
      {},
      {...snapshot}..remove('lessons'),
      {...snapshot, 'version': 999},
      {...snapshot, 'countdowns': null},
      {
        ...snapshot,
        'lessons': [manual.copyWith(date: '2027-02-30').toMap()]
      },
      {
        ...snapshot,
        'templates': [
          {...template.toMap(), 'weekdays': 'bad'}
        ]
      },
    ]) {
      await expectLater(repo.restoreSnapshot(invalid), throwsFormatException);
      expect((await repo.getLesson(manual.id))?.name, manual.name);
      expect(await repo.getCountdowns(), isNotEmpty);
    }
  });

  test('旧备份迁移分组并保留已有倒计时，新备份可往返', () async {
    final student = Student.create(name: '林同学');
    final old = {
      'version': 1,
      'students': [
        {...student.toMap(), 'group_name': '一班'}
      ],
      'templates': [
        {...template.toMap(), 'group_name': '一班'}
      ],
      'lessons': [manual.toMap()],
    };
    await repo.restoreSnapshot(old);
    await repo.restoreSnapshot(await repo.exportSnapshot());
    final group = (await repo.getGroups()).single;
    expect(group.name, '一班');
    expect((await repo.getStudents()).single.groupId, group.id);
    expect((await repo.getTemplates()).single.groupId, group.id);
    expect(await repo.getCountdowns(), isNotEmpty);
    expect((await repo.getAllLessons()).single.id, manual.id);
  });
}
