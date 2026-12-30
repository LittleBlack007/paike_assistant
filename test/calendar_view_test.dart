import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/widgets/calendar_view.dart';

void main() {
  testWidgets('CalendarView shows holiday and lunar labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CalendarView(
              month: DateTime(2027, 2),
              lessons: const [],
              filterTemplateIds: const [],
              onDayTap: (_) {},
              onLessonLongPress: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('除夕'), findsOneWidget);
    expect(find.text('春节'), findsOneWidget);
    expect(find.text('元宵'), findsOneWidget);
    expect(find.text('廿九'), findsWidgets);
  });

  testWidgets('CalendarColorLegend does not overflow with long names',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(14),
            child: CalendarColorLegend(
              items: [
                (
                  name: 'PianoMasterclassPianoMasterclass',
                  color: AppColors.primary,
                ),
                (name: '钢琴班', color: AppColors.green),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('钢琴班'), findsOneWidget);
  });

  testWidgets('CalendarView shows countdown title in day cell', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CalendarView(
              month: DateTime(2027, 10),
              lessons: [
                Lesson.create(
                  date: '2027-10-01',
                  name: '钢琴课',
                  startTime: '09:00',
                  endTime: '10:00',
                  color: '#4F6EF7',
                  studentIds: const [],
                ),
              ],
              countdownMarks: const {
                '2027-10-01': [
                  CountdownMark(title: '认识周年', color: AppColors.primary),
                ],
              },
              filterTemplateIds: const [],
              onDayTap: (_) {},
              onLessonLongPress: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('认识周年'), findsOneWidget);
    expect(find.text('钢琴课'), findsOneWidget);
  });
}
