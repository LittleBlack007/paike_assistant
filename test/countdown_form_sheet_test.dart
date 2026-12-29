import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/screens/countdown_form_sheet.dart';
import 'package:paike_assistant/state/app_providers.dart';

class _CountdownRepository extends AppRepository {
  CountdownEvent? saved;

  @override
  Future<List<AppGroup>> getGroups() async => const [];
  @override
  Future<List<Student>> getStudents({bool includeDeleted = false}) async =>
      const [];
  @override
  Future<List<CourseTemplate>> getTemplates(
          {bool includeDeleted = false}) async =>
      const [];
  @override
  Future<List<Lesson>> getLessons(String month) async => const [];
  @override
  Future<List<CountdownEvent>> getCountdowns() async =>
      saved == null ? const [] : [saved!];
  @override
  Future<void> saveCountdown(CountdownEvent event) async {
    saved = event;
  }
}

void main() {
  testWidgets('countdown form saves a new event', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    final repo = _CountdownRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [repositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showCountdownFormSheet(ctx),
                child: const Text('打开表单'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开表单'));
    await tester.pumpAndSettle();
    expect(find.text('添加倒计时日程'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '期末考');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(repo.saved, isNotNull);
    expect(repo.saved!.title, '期末考');
    expect(repo.saved!.targetDate, isNotEmpty);
  });
}
