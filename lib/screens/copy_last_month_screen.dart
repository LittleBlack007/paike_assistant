import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/calendar_view.dart';
import 'package:paike_assistant/widgets/common.dart';

class CopyLastMonthScreen extends ConsumerWidget {
  const CopyLastMonthScreen({super.key});

  Future<void> _execute(
    BuildContext context,
    WidgetRef ref,
    CopyPolicy policy,
  ) async {
    final month = ref.read(selectedMonthProvider);
    final monthKey = DateUtilsX.monthKey(month);
    final allLessons = ref.read(allLessonsProvider).value ?? const <Lesson>[];
    final templates = ref.read(allTemplatesProvider).value ?? const [];

    final result = ScheduleService.copyLastMonthLessons(
      targetMonth: month,
      allLessons: allLessons,
      templates: templates,
    );
    await ref.read(repositoryProvider).commitCopy(
          month: monthKey,
          copied: result.lessons,
          policy: policy,
        );
    if (!context.mounted) return;
    refreshData(ref);
    final skipped = result.skippedTemplates.isEmpty
        ? ''
        : '（跳过已删除/指定日期模板：${result.skippedTemplates.join('、')}）';
    showToast(context, '已复制 ${result.lessons.length} 节课$skipped');
    context.go('/calendar');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final monthKey = DateUtilsX.monthKey(month);
    final previous = DateUtilsX.addMonths(month, -1);
    final lessons = ref.watch(lessonsProvider(monthKey)).value ?? const <Lesson>[];
    final studentsAsync = ref.watch(allStudentsProvider);
    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final allLessons = ref.read(allLessonsProvider).value ?? const <Lesson>[];
    final currentCount = allLessons
        .where((l) => DateUtilsX.monthKey(DateUtilsX.parseDate(l.date)) == monthKey)
        .length;

    return Scaffold(
      appBar: AppNavBar(
        title: '排课日历',
        onBack: () => context.go('/calendar'),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: CalendarView(
                month: month,
                lessons: lessons,
                studentNames: studentNames,
                filterTemplateIds: const [],
                onDayTap: (_) {},
                onLessonLongPress: (_) {},
              ),
            ),
          ),
          Container(
            color: const Color(0x80121820),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '复制 ${DateUtilsX.monthLabel(previous)} 排课到 ${DateUtilsX.monthLabel(month)}？',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '按「星期几 + 时间」平移日期；已删除的模板与指定日期模板自动跳过。\n'
                    '${currentCount > 0 ? '当月已有 $currentCount 条记录，请选择处理方式：' : '当月暂无排课，将直接生成：'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.sub, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          text: '取消',
                          style: AppButtonStyle.ghost,
                          height: 36,
                          onPressed: () => context.go('/calendar'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          text: '追加',
                          style: AppButtonStyle.outline,
                          height: 36,
                          onPressed: () => _execute(context, ref, CopyPolicy.append),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          text: '覆盖',
                          height: 36,
                          onPressed: () => _execute(context, ref, CopyPolicy.overwrite),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
