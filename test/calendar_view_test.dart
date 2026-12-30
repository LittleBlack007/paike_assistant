import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
