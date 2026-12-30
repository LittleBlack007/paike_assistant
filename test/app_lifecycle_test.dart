import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/app.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/screens/calendar_screen.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository extends AppRepository {
  int countdownReads = 0;
  String title = '考试';

  @override
  Future<void> seedIfEmpty() async {}
  @override
  Future<List<Lesson>> getLessons(String month) async => [];
  @override
  Future<Lesson?> getLesson(String id) async => null;
  @override
  Future<List<Lesson>> getAllLessons() async => [];
  @override
  Future<List<Student>> getStudents({bool includeDeleted = false}) async => [];
  @override
  Future<List<CourseTemplate>> getTemplates(
          {bool includeDeleted = false}) async =>
      [];
  @override
  Future<List<CountdownEvent>> getCountdowns() async {
    countdownReads++;
    return [
      CountdownEvent.create(
          title: title, targetDate: '2099-01-02', pinToWidget: true)
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.paike.paike_assistant/widget');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _Repository repo;
  late ProviderContainer container;
  late List<String> sent;
  Completer<void>? blocked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _Repository();
    container = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repo)]);
    sent = [];
    blocked = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent.add(call.arguments['name'] as String);
      await blocked?.future;
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    container.dispose();
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const PaikeApp()));
    await tester.pumpAndSettle();
  }

  testWidgets('英文系统下日期滚轮、系统按钮、文本菜单和时间选择器使用中文', (tester) async {
    tester.binding.platformDispatcher.localeTestValue =
        const Locale('en', 'US');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    await launch(tester);
    final context = tester.element(find.byType(CalendarScreen));
    expect(Localizations.localeOf(context), const Locale('zh', 'CN'));
    expect(MaterialLocalizations.of(context).closeButtonLabel, '关闭');
    expect(MaterialLocalizations.of(context).viewLicensesButtonLabel, '查看许可');
    final cupertino = CupertinoLocalizations.of(context);
    expect(cupertino.copyButtonLabel, '复制');
    expect(cupertino.datePickerDateOrder, DatePickerDateOrder.ymd);
    expect(cupertino.datePickerMonth(12), contains('月'));
    final date =
        showAppDatePicker(context, initialDate: DateTime(2027, 12, 24));
    await tester.pumpAndSettle();
    expect(find.text(cupertino.datePickerMonth(12)), findsOneWidget);
    final title = tester.widget<RichText>(find.descendant(
      of: find.text('选择日期'),
      matching: find.byType(RichText),
    ));
    expect(title.text.style?.decoration, isNot(TextDecoration.underline));
    expect(title.text.style?.color, isNot(const Color(0xffff0000)));
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(await date, DateTime(2027, 12, 24));
    final time = showAppTimePicker(context, value: '17:45');
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .use24hFormat,
        isTrue);
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(await time, '17:45');
  });

  testWidgets('连续回到前台和普通数据刷新不重复查倒计时或写入小组件', (tester) async {
    await launch(tester);
    expect(sent, ['考试']);
    for (var i = 0; i < 30; i++) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }
    refreshData(tester.element(find.byType(CalendarScreen)) as WidgetRef);
    await tester.pumpAndSettle();
    expect(repo.countdownReads, 1);
    expect(sent, ['考试']);
    await tester.pumpWidget(const SizedBox());
    container.invalidate(countdownsProvider);
    await tester.pumpAndSettle();
    expect(repo.countdownReads, 1);
  });

  testWidgets('同步未完成时只补发最新修改，之后不再自触发', (tester) async {
    blocked = Completer<void>();
    await launch(tester);
    for (var i = 0; i < 10; i++) {
      repo.title = '修改$i';
      container.invalidate(countdownsProvider);
      await tester.pumpAndSettle();
    }
    expect(sent, ['考试']);
    blocked!.complete();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    expect(sent, ['考试', '修改9']);
  });

  testWidgets('重复关闭个人资料弹窗会释放两项输入控制器', (tester) async {
    await launch(tester);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('小飞侠'));
      await tester.pumpAndSettle();
      final fields =
          tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
      expect(fields, hasLength(2));
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      for (final field in fields) {
        expect(() => field.controller!.addListener(() {}), throwsFlutterError);
      }
    }
  });

  test('离开页面后可释放按月、按课程及全量查询的缓存', () async {
    for (final provider in [
      lessonsProvider('2027-02'),
      monthlyStatsProvider('2027-02'),
      lessonProvider('lesson-1'),
      allLessonsProvider,
    ]) {
      final subscription = container.listen(provider, (_, __) {});
      expect(container.exists(provider), isTrue);
      subscription.close();
      await container.pump();
      expect(container.exists(provider), isFalse);
    }
  });
}
