import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
