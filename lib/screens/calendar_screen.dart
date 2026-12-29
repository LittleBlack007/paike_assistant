import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/calendar_view.dart';
import 'package:paike_assistant/widgets/common.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  Future<void> _deleteLesson(
      BuildContext context, WidgetRef ref, Lesson lesson) async {
    final ok = await showConfirm(
      context,
      title: '删除课程',
      message: '确定删除 ${lesson.date} ${lesson.startTime} 的「${lesson.name}」吗？\n'
          '如需保留统计记录，请在课程详情中选择「整节取消」。',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await ref.read(repositoryProvider).deleteLesson(lesson.id);
    if (!context.mounted) return;
    refreshData(ref);
    showToast(context, '已删除课程');
  }

  void _openFilter(
      BuildContext context, WidgetRef ref, List<CourseTemplate> templates) {
    showAppBottomSheet(
      context,
      title: '筛选课程',
      child: StatefulBuilder(
        builder: (ctx, setState) {
          final selected = ref.watch(courseFilterProvider);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: templates.map((t) {
                  final active = selected.contains(t.id);
                  return ChipToggle(
                    label: t.name,
                    selected: active,
                    onTap: () {
                      setState(() {});
                      final next = List<String>.from(selected);
                      if (active) {
                        next.remove(t.id);
                      } else {
                        next.add(t.id);
                      }
                      ref.read(courseFilterProvider.notifier).state = next;
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: '清空筛选',
                      style: AppButtonStyle.ghost,
                      onPressed: () {
                        ref.read(courseFilterProvider.notifier).state =
                            <String>[];
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      text: '确定',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final monthKey = DateUtilsX.monthKey(month);
    final lessonsAsync = ref.watch(lessonsProvider(monthKey));
    final templatesAsync = ref.watch(templatesProvider);
    final studentsAsync = ref.watch(allStudentsProvider);
    final filterIds = ref.watch(courseFilterProvider);

    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final templates = templatesAsync.value ?? const [];
    final lessons = lessonsAsync.value ?? const <Lesson>[];
    final visibleLessons = filterIds.isEmpty
        ? lessons
        : lessons
            .where(
                (l) => l.templateId != null && filterIds.contains(l.templateId))
            .toList();

    return Scaffold(
      appBar: AppNavBar(
        title: '排课日历',
        actions: [
          IconButton(
            tooltip: '添加课程',
            onPressed: () => context.push('/calendar/add'),
            icon: const Icon(Icons.add_circle_outline),
          ),
          IconButton(
            tooltip: '月度统计',
            onPressed: () => context.push('/stats'),
            icon: const Icon(Icons.bar_chart_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, size: 22),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(selectedMonthProvider.notifier)
                          .state = DateUtilsX.addMonths(month, -1),
                    ),
                    Text(
                      DateUtilsX.monthLabel(month),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, size: 22),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(selectedMonthProvider.notifier)
                          .state = DateUtilsX.addMonths(month, 1),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => context.push('/stats'),
                  child: Text(
                    '本月 ${visibleLessons.length} 节课',
                    style: const TextStyle(fontSize: 12, color: AppColors.sub),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: '批量排课',
                    icon: Icons.add_circle_outline,
                    height: 36,
                    onPressed: () => context.push('/calendar/batch'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    text: '复制上月',
                    icon: Icons.content_copy,
                    style: AppButtonStyle.outline,
                    height: 36,
                    onPressed: () => context.push('/calendar/copy'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    text:
                        filterIds.isEmpty ? '筛选课程' : '筛选(${filterIds.length})',
                    icon: Icons.filter_list,
                    style: AppButtonStyle.ghost,
                    height: 36,
                    onPressed: () => _openFilter(context, ref, templates),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (lessonsAsync.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              CalendarView(
                month: month,
                lessons: lessons,
                studentNames: studentNames,
                filterTemplateIds: filterIds,
                onDayTap: (day) => context
                    .push('/calendar/day?date=${DateUtilsX.dateKey(day)}'),
                onLessonLongPress: (lesson) =>
                    _deleteLesson(context, ref, lesson),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: templates.map((t) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: AppColors.fromHex(t.color),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Text(t.name,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.sub)),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            const NoteCard('日历中显示课程名与学生姓名；点击日期查看当日完整课表并添加课程，长按课程块可快捷删除。'),
          ],
        ),
      ),
    );
  }
}
