import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/screens/countdown_form_sheet.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/holiday_service.dart';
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
      child: Consumer(
        builder: (ctx, sheetRef, _) {
          final selected = sheetRef.watch(courseFilterProvider);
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
                      final next = List<String>.from(selected);
                      if (active) {
                        next.remove(t.id);
                      } else {
                        next.add(t.id);
                      }
                      sheetRef.read(courseFilterProvider.notifier).state = next;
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
                        sheetRef.read(courseFilterProvider.notifier).state =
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

  void _openMonthPicker(BuildContext context, WidgetRef ref, DateTime month) {
    var year = month.year;
    final now = DateTime.now();
    showAppBottomSheet(
      context,
      title: '选择月份',
      child: StatefulBuilder(
        builder: (ctx, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(AppIcons.back, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        year <= 2000 ? null : () => setState(() => year--),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '$year年',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.forward, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        year >= 2100 ? null : () => setState(() => year++),
                  ),
                  TextButton(
                    onPressed: () {
                      ref.read(selectedMonthProvider.notifier).state =
                          DateUtilsX.monthOf(now);
                      Navigator.pop(ctx);
                    },
                    child: const Text(
                      '本月',
                      style: TextStyle(fontSize: 13, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.4,
                ),
                itemBuilder: (context, index) {
                  final m = index + 1;
                  final selected = year == month.year && m == month.month;
                  final isCurrent = year == now.year && m == now.month;
                  return Material(
                    color: selected
                        ? AppColors.primary
                        : (isCurrent
                            ? AppColors.primaryLight
                            : const Color(0x80FFFFFF)),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        ref.read(selectedMonthProvider.notifier).state =
                            DateTime(year, m, 1);
                        Navigator.pop(ctx);
                      },
                      child: Center(
                        child: Text(
                          '$m月',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  );
                },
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
    final countdownsAsync = ref.watch(countdownsProvider);
    final filters = ref.watch(courseFilterProvider);
    final nextHoliday = HolidayService.nextHoliday();

    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final templates = templatesAsync.value ?? const [];
    final filterIds =
        filters.where((id) => templates.any((t) => t.id == id)).toList();
    final lessons = lessonsAsync.value ?? const <Lesson>[];
    final visibleLessons = filterIds.isEmpty
        ? lessons
        : lessons
            .where(
                (l) => l.templateId != null && filterIds.contains(l.templateId))
            .toList();
    final countdownMarks = <String, List<CountdownMark>>{};
    final grid = DateUtilsX.gridDays(month);
    for (final c in countdownsAsync.value ?? <CountdownEvent>[]) {
      // 年度日程在 42 天的月历范围内最多出现一次。
      final occurrence = c.nextDate(grid.first);
      if (occurrence.isBefore(grid.first) || occurrence.isAfter(grid.last)) {
        continue;
      }
      countdownMarks
          .putIfAbsent(DateUtilsX.dateKey(occurrence), () => [])
          .add(CountdownMark(title: c.title, color: c.colorValue));
    }

    return Scaffold(
      appBar: AppNavBar(
        title: '排课日历',
        actions: [
          IconButton(
            tooltip: '添加课程',
            onPressed: () => context.push('/calendar/add'),
            icon: const Icon(AppIcons.addCircle),
          ),
          IconButton(
            tooltip: '月度统计',
            onPressed: () => context.push('/stats'),
            icon: const Icon(AppIcons.chart),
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
                      icon: const Icon(AppIcons.back, size: 22),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(selectedMonthProvider.notifier)
                          .state = DateUtilsX.addMonths(month, -1),
                    ),
                    InkWell(
                      onTap: () => _openMonthPicker(context, ref, month),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateUtilsX.monthLabel(month),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 3),
                            const Icon(AppIcons.chevronDown,
                                size: 15, color: AppColors.sub),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(AppIcons.forward, size: 22),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(selectedMonthProvider.notifier)
                          .state = DateUtilsX.addMonths(month, 1),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => context.push('/stats'),
                      child: Text(
                        '本月 ${visibleLessons.length} 节课',
                        style:
                            const TextStyle(fontSize: 12, color: AppColors.sub),
                      ),
                    ),
                    if (nextHoliday != null)
                      InkWell(
                        onTap: () => context.push(
                          '/calendar/day?date=${DateUtilsX.dateKey(nextHoliday.date)}',
                        ),
                        child: Text(
                          nextHoliday.daysUntil(DateTime.now()) == 0
                              ? '今天 ${nextHoliday.name}'
                              : '距离${nextHoliday.shortName} 剩${nextHoliday.daysUntil(DateTime.now())}天',
                          style: const TextStyle(
                              fontSize: 10.5, color: AppColors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _actionPill(
                  text: '批量排课',
                  icon: AppIcons.addCircle,
                  onTap: () => context.push('/calendar/batch'),
                ),
                const SizedBox(width: 6),
                _actionPill(
                  text: '复制上月',
                  icon: AppIcons.copy,
                  outlined: true,
                  onTap: () => context.push('/calendar/copy'),
                ),
                const SizedBox(width: 6),
                _actionPill(
                  text: '倒计时',
                  icon: AppIcons.clock,
                  outlined: true,
                  onTap: () => showCountdownFormSheet(context),
                ),
                const SizedBox(width: 6),
                const Spacer(),
                _actionPill(
                  text: filterIds.isEmpty ? '筛选' : '筛选(${filterIds.length})',
                  icon: AppIcons.filter,
                  ghost: true,
                  onTap: () => _openFilter(context, ref, templates),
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
                countdownMarks: countdownMarks,
                filterTemplateIds: filterIds,
                onDayTap: (day) => context
                    .push('/calendar/day?date=${DateUtilsX.dateKey(day)}'),
                onLessonLongPress: (lesson) =>
                    _deleteLesson(context, ref, lesson),
              ),
            const SizedBox(height: 12),
            CalendarColorLegend(
              items: [
                for (final t in templates)
                  (name: t.name, color: AppColors.fromHex(t.color)),
              ],
            ),
            const SizedBox(height: 8),
            const NoteCard('日历中显示农历、节假日与课程名；点击日期查看当日完整课表并添加课程，长按课程块可快捷删除。'),
          ],
        ),
      ),
    );
  }

  Widget _actionPill({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
    bool outlined = false,
    bool ghost = false,
  }) {
    final foreground = ghost ? AppColors.sub : AppColors.primary;
    final background = ghost
        ? const Color(0x80FFFFFF)
        : (outlined ? AppColors.glassSurface : AppColors.primaryLight);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(9),
            border: outlined
                ? Border.all(color: AppColors.primary.withValues(alpha: 0.35))
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
