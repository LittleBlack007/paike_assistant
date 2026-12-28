import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/screens/groups_screen.dart';
import 'package:paike_assistant/screens/student_form_screen.dart';
import 'package:paike_assistant/screens/template_form_screen.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';

class _FakeRepository extends AppRepository {
  final List<Student> students;
  final List<CourseTemplate> templates;
  final List<AppGroup> groups;
  Student? lastSavedStudent;
  CourseTemplate? lastSavedTemplate;

  _FakeRepository(this.students, this.templates, this.groups) : super();

  @override
  Future<List<AppGroup>> getGroups() async => List.from(groups);

  @override
  Future<void> saveGroup(AppGroup g) async => groups.add(g);

  @override
  Future<void> renameGroup(String id, String name) async {
    final index = groups.indexWhere((g) => g.id == id);
    if (index >= 0) groups[index] = groups[index].copyWith(name: name);
  }

  @override
  Future<void> deleteGroup(String id) async {
    groups.removeWhere((g) => g.id == id);
    for (var i = 0; i < students.length; i++) {
      if (students[i].groupId == id) students[i] = students[i].copyWith(clearGroupId: true);
    }
    for (var i = 0; i < templates.length; i++) {
      if (templates[i].groupId == id) templates[i] = templates[i].copyWith(clearGroupId: true);
    }
  }

  @override
  Future<List<Student>> getStudents({bool includeDeleted = false}) async =>
      List.from(students);

  @override
  Future<List<CourseTemplate>> getTemplates({bool includeDeleted = false}) async =>
      List.from(templates);

  @override
  Future<void> saveStudent(Student s) async => lastSavedStudent = s;

  @override
  Future<void> saveTemplate(CourseTemplate t) async => lastSavedTemplate = t;
}

Widget _wrap(Widget child, _FakeRepository repo) => ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [GoRoute(path: '/', builder: (_, __) => child)],
        ),
      ),
    );

void main() {
  testWidgets('编辑学生页可选择分组并保存 groupId', (tester) async {
    final group = AppGroup.create(name: '钢琴班');
    final student = Student.create(name: '林小雨', groupId: group.id);
    final repo = _FakeRepository([student], const [], [group]);
    await tester.pumpWidget(_wrap(StudentFormScreen(studentId: student.id), repo));
    await tester.pumpAndSettle();
    expect(find.text('编辑学生'), findsOneWidget);
    expect(find.text('分组'), findsOneWidget);
    expect(find.text('钢琴班'), findsOneWidget);

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(repo.lastSavedStudent?.groupId, group.id);
  });

  testWidgets('编辑课程模板页可选择分组与排课方式', (tester) async {
    final group = AppGroup.create(name: '美术组');
    final template = CourseTemplate.create(
      name: '素描班',
      groupId: group.id,
      weekdays: const [1],
      startTime: '14:00',
      endTime: '15:00',
      color: '#4F6EF7',
    );
    final repo = _FakeRepository(const [], [template], [group]);
    await tester
        .pumpWidget(_wrap(TemplateFormScreen(templateId: template.id), repo));
    await tester.pumpAndSettle();
    expect(find.text('编辑课程模板'), findsOneWidget);
    expect(find.text('分组'), findsOneWidget);
    expect(find.text('美术组'), findsOneWidget);
    expect(find.text('按星期几重复'), findsOneWidget);
    expect(find.text('指定某一天'), findsOneWidget);

    await tester.tap(find.text('未分组'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(repo.lastSavedTemplate?.groupId, isNull);
  });

  testWidgets('分组管理页支持新增、修改与删除分组', (tester) async {
    final group = AppGroup.create(name: '钢琴班');
    final repo = _FakeRepository(const [], const [], [group]);
    await tester.pumpWidget(_wrap(const GroupsScreen(), repo));
    await tester.pumpAndSettle();
    expect(find.text('分组管理'), findsOneWidget);
    expect(find.text('钢琴班'), findsOneWidget);

    // 新增分组
    await tester.enterText(find.byType(TextField).first, '启蒙班');
    await tester.tap(find.text('新增分组').last);
    await tester.pumpAndSettle();
    expect(repo.groups.map((g) => g.name), contains('启蒙班'));

    // 改名
    await tester.tap(find.text('钢琴班'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '进阶班');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(repo.groups.map((g) => g.name), contains('进阶班'));

    // 删除
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除').last);
    await tester.pumpAndSettle();
    expect(repo.groups.map((g) => g.name), isNot(contains('进阶班')));
  });
}
