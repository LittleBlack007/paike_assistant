import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/calendar_view.dart';
import 'package:paike_assistant/widgets/common.dart';

class CopyLastMonthScreen extends ConsumerStatefulWidget {
  const CopyLastMonthScreen({super.key});

  @override
  ConsumerState<CopyLastMonthScreen> createState() =>
      _CopyLastMonthScreenState();
}

class _CopyLastMonthScreenState extends ConsumerState<CopyLastMonthScreen> {
  bool _saving = false;

  Future<void> _execute(
      String month, CopyResult result, CopyPolicy policy) async {
    if (_saving || result.lessons.isEmpty) return;
    setState(() => _saving = true);
    final int inserted;
    try {
      inserted = await ref.read(repositoryProvider).commitCopy(
            month: month,
            copied: result.lessons,
            policy: policy,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, '复制失败，原课表已保留，请重试');
      return;
    }
    if (!mounted) return;
    refreshData(ref);
    final skipped = result.skippedTemplates.isEmpty
        ? ''
        : '（跳过已删除/指定日期模板：${result.skippedTemplates.join('、')}）';
    showToast(
        context, inserted == 0 ? '这些课程已复制，无需追加' : '已复制 $inserted 节课$skipped');
    popOrGo(context, '/calendar');
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final monthKey = DateUtilsX.monthKey(month);
    final previous = DateUtilsX.addMonths(month, -1);
    final allLessonsAsync = ref.watch(allLessonsProvider);
    final allTemplatesAsync = ref.watch(allTemplatesProvider);
    final studentsAsync = ref.watch(allStudentsProvider);
    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final allLessons = allLessonsAsync.valueOrNull ?? const <Lesson>[];
    final lessons =
        allLessons.where((l) => l.date.startsWith('$monthKey-')).toList();
    final failed = allLessonsAsync.hasError || allTemplatesAsync.hasError;
    final ready =
        !failed && !allLessonsAsync.isLoading && !allTemplatesAsync.isLoading;
    final result = ready
        ? ScheduleService.copyLastMonthLessons(
            targetMonth: month,
            allLessons: allLessons,
            templates: allTemplatesAsync.requireValue,
          )
        : const CopyResult(lessons: []);
    final canCopy = result.lessons.isNotEmpty && !_saving;

    return Scaffold(
      appBar: AppNavBar(
        title: '排课日历',
        onBack: () => popOrGo(context, '/calendar'),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SingleChildScrollView(
                  child: CalendarView(
                month: month,
                lessons: lessons,
                studentNames: studentNames,
                filterTemplateIds: const [],
                onDayTap: (_) {},
                onLessonLongPress: (_) {},
              )),
            ),
          ),
          Container(
            color: const Color(0x80121820),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.glassSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ready
                        ? '复制 ${DateUtilsX.monthLabel(previous)} 排课到 ${DateUtilsX.monthLabel(month)}？'
                        : failed
                            ? '无法读取课表，请返回重试'
                            : '正在准备复制数据…',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (ready)
                    Text(
                      result.lessons.isEmpty
                          ? '上月没有可复制的课程。已删除的模板和指定日期模板会自动跳过。'
                          : '按星期和时间可复制 ${result.lessons.length} 节课。\n'
                              '${lessons.isNotEmpty ? '追加会保留原课表，覆盖将删除当月全部 ${lessons.length} 条记录。' : '当月暂无排课。'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.sub, height: 1.5),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          text: '取消',
                          style: AppButtonStyle.ghost,
                          height: 44,
                          onPressed: _saving
                              ? null
                              : () => popOrGo(context, '/calendar'),
                        ),
                      ),
                      if (result.lessons.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppButton(
                            text: '追加',
                            style: AppButtonStyle.outline,
                            height: 44,
                            onPressed: canCopy
                                ? () => _execute(
                                    monthKey, result, CopyPolicy.append)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppButton(
                            text: '覆盖',
                            style: AppButtonStyle.danger,
                            height: 44,
                            onPressed: canCopy
                                ? () => _execute(
                                    monthKey, result, CopyPolicy.overwrite)
                                : null,
                          ),
                        ),
                      ],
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
