import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/router/app_router.dart';
import 'package:paike_assistant/screens/add_lesson_screen.dart';
import 'package:paike_assistant/screens/calendar_screen.dart';
import 'package:paike_assistant/screens/copy_last_month_screen.dart';
import 'package:paike_assistant/screens/countdowns_screen.dart';
import 'package:paike_assistant/screens/day_lessons_screen.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/calendar_view.dart';
import 'package:paike_assistant/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _student = Student.create(name: '小雨');
final _lesson = Lesson.create(
  date: '2027-02-06',
  name: '钢琴',
  color: '#4F6EF7',
  startTime: '09:00',
  endTime: '10:00',
  studentIds: [_student.id],
);
final _birthday = CountdownEvent.create(
  title: '生日',
  targetDate: '2026-02-17',
  repeatMode: CountdownRepeatMode.lunar,
);

Widget _screen([Widget? screen]) => ProviderScope(
      overrides: [
        selectedMonthProvider.overrideWith((ref) => DateTime(2027, 2)),
        lessonsProvider.overrideWith((ref, month) async => [_lesson]),
        allLessonsProvider.overrideWith((ref) async => [_lesson]),
        allStudentsProvider.overrideWith((ref) async => [_student]),
        groupsProvider.overrideWith((ref) async => []),
        templatesProvider.overrideWith((ref) async => []),
        allTemplatesProvider.overrideWith((ref) async => []),
        countdownsProvider.overrideWith((ref) async => [_birthday]),
      ],
      child: screen == null
          ? Consumer(
              builder: (context, ref, _) => MaterialApp.router(
                    theme: AppTheme.light(),
                    routerConfig: ref.watch(appRouterProvider),
                  ))
          : MaterialApp(home: screen),
    );

void main() {
  test('首次导出须等课表和学生都加载完成，并在数据更新后重新统计', () async {
    var lessons = Completer<List<Lesson>>();
    final students = Completer<List<Student>>();
    final container = ProviderContainer(overrides: [
      lessonsProvider.overrideWith((ref, month) => lessons.future),
      allStudentsProvider.overrideWith((ref) => students.future),
    ]);
    addTearDown(container.dispose);
    final provider = monthlyStatsProvider('2027-02');
    final result = container.read(provider.future);
    lessons.complete([_lesson]);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(provider).isLoading, isTrue);
    students.complete([_student]);
    final stats = await result;
    expect(stats.totalSessions, 1);
    expect(stats.students.single.name, '小雨');
    expect(stats.byStudent[_student.id], 1);
    lessons = Completer<List<Lesson>>()..complete([]);
    container.invalidate(lessonsProvider);
    expect((await container.read(provider.future)).totalSessions, 0);
  });

  testWidgets('无可复制课程时不显示覆盖和追加按钮', (tester) async {
    await tester.pumpWidget(_screen(const CopyLastMonthScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('上月没有可复制'), findsOneWidget);
    expect(find.text('覆盖'), findsNothing);
    expect(find.text('追加'), findsNothing);
  });

  testWidgets('同一弹窗内反复点学生会切换选中状态', (tester) async {
    await tester.pumpWidget(_screen(const AddLessonScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('手动新建'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('＋ 添加'));
    await tester.tap(find.text('＋ 添加'));
    await tester.pumpAndSettle();
    final chip = find.widgetWithText(ChipToggle, '小雨');
    for (final selected in [true, false, true]) {
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChipToggle>(chip).selected, selected);
    }
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('小雨 ×'), findsOneWidget);
  });

  testWidgets('月历按所选年份标记农历重复日程', (tester) async {
    await tester.pumpWidget(_screen(const CalendarScreen()));
    await tester.pumpAndSettle();
    final calendar = tester.widget<CalendarView>(find.byType(CalendarView));
    expect(calendar.countdownMarks['2027-02-06']?.single.title, '生日');
  });

  testWidgets('当日课表与月历展示同一天的重复日程', (tester) async {
    await tester
        .pumpWidget(_screen(const DayLessonsScreen(dateKey: '2027-02-06')));
    await tester.pumpAndSettle();
    expect(find.textContaining('生日'), findsOneWidget);
    final days = DateUtilsX.daysBetween(DateTime.now(), DateTime(2027, 2, 6));
    final label = days < 0
        ? '已过 ${-days} 天'
        : days == 0
            ? '今天'
            : '还有 $days 天';
    expect(find.text('生日 · $label'), findsOneWidget);
  });

  testWidgets('从我的打开倒计时并返回原页面', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('倒计时日程'));
    await tester.pumpAndSettle();
    expect(find.byType(CountdownsScreen), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.back).first);
    await tester.pumpAndSettle();
    expect(find.text('本地备份与恢复'), findsOneWidget);
  });

  testWidgets('在月历中打开较早年份后仍可以选日期', (tester) async {
    await tester
        .pumpWidget(_screen(const DayLessonsScreen(dateKey: '2019-01-01')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选日期'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏日历同一天多节课、倒计时和取消状态不溢出', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cancelled = _lesson.copyWith(status: LessonStatus.cancelled);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        lessonsProvider.overrideWith((ref, month) async => [
              cancelled,
              _lesson,
              for (int i = 0; i < 3; i++)
                cancelled.copyWith(date: '2027-02-07'),
            ]),
        templatesProvider.overrideWith((ref) async => []),
        selectedMonthProvider.overrideWith((ref) => DateTime(2027, 2)),
        countdownsProvider.overrideWith((ref) async => [_birthday]),
        allStudentsProvider.overrideWith((ref) async => [_student]),
      ],
      child: const MaterialApp(home: CalendarScreen()),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('+1'), findsNWidgets(2));
  });
}
