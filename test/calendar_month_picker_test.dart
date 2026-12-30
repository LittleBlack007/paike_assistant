import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/screens/calendar_screen.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';

class _EmptyRepository extends AppRepository {
  @override
  Future<void> seedIfEmpty() async {}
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
  Future<List<CountdownEvent>> getCountdowns() async => const [];
}

void main() {
  testWidgets('month header opens a month picker sheet', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(_EmptyRepository()),
          selectedMonthProvider.overrideWith((ref) => DateTime(2026, 12)),
        ],
        child: const MaterialApp(home: CalendarScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('2026年12月'));
    await tester.pumpAndSettle();
    expect(find.text('选择月份'), findsOneWidget);
    expect(find.text('2026年'), findsOneWidget);
    expect(find.text('12月'), findsOneWidget);

    await tester.tap(find.text('3月').last);
    await tester.pumpAndSettle();
    expect(find.text('2026年3月'), findsOneWidget);

    await tester.tap(find.text('2026年3月'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.forward).last);
    await tester.pumpAndSettle();
    expect(find.text('2027年'), findsOneWidget);
    await tester.tap(find.text('1月').last);
    await tester.pumpAndSettle();
    expect(find.text('2027年1月'), findsOneWidget);
  });
}
