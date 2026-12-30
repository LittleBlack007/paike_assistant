import 'package:flutter/material.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/services/holiday_service.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';

/// 日历格子上的倒计时标记（标题 + 日程颜色）。
class CountdownMark {
  final String title;
  final Color color;

  const CountdownMark({required this.title, required this.color});
}

class CalendarView extends StatelessWidget {
  final DateTime month;
  final List<Lesson> lessons;
  final Map<String, String> studentNames;
  final Map<String, List<CountdownMark>> countdownMarks;
  final List<String> filterTemplateIds;
  final ValueChanged<DateTime> onDayTap;
  final ValueChanged<Lesson> onLessonLongPress;

  const CalendarView({
    super.key,
    required this.month,
    required this.lessons,
    this.studentNames = const {},
    this.countdownMarks = const {},
    required this.filterTemplateIds,
    required this.onDayTap,
    required this.onLessonLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final byDate = <String, List<Lesson>>{};
    for (final l in lessons) {
      if (filterTemplateIds.isNotEmpty) {
        if (l.templateId == null ||
            !filterTemplateIds.contains(l.templateId!)) {
          continue;
        }
      }
      byDate.putIfAbsent(l.date, () => []).add(l);
    }
    final days = DateUtilsX.gridDays(month);
    final today = DateTime.now();
    final monthKey = DateUtilsX.monthKey(month);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.glassSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: List.generate(
                7,
                (i) => Expanded(
                      child: Center(
                        child: Text(
                          '周${DateUtilsX.weekNames[i + 1]}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.sub),
                        ),
                      ),
                    )),
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 0.36,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final inMonth = DateUtilsX.monthKey(day) == monthKey;
              final isToday = DateUtilsX.sameDay(day, today);
              final holiday = HolidayService.holidayOn(day);
              final shortLabel =
                  holiday?.shortName ?? HolidayService.lunarLabel(day);
              final dayLessons =
                  byDate[DateUtilsX.dateKey(day)] ?? const <Lesson>[];
              final dayCountdowns =
                  countdownMarks[DateUtilsX.dateKey(day)] ?? const <CountdownMark>[];
              final hasCountdown = dayCountdowns.isNotEmpty;
              // 有倒计时标记时最多展示 1 条课程，避免格子内容溢出。
              final lessonLimit = hasCountdown ? 1 : 2;
              final maxShow =
                  dayLessons.length > lessonLimit ? lessonLimit : dayLessons.length;

              return Opacity(
                opacity: inMonth ? 1 : 0.38,
                child: GestureDetector(
                  onTap: () => onDayTap(day),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              decoration: isToday
                                  ? BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(9),
                                    )
                                  : null,
                              child: Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: isToday
                                      ? Colors.white
                                      : (holiday != null
                                          ? AppColors.red
                                          : AppColors.ink),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                              left: 1, top: 2, bottom: 3),
                          child: Text(
                            shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: holiday != null
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: holiday != null
                                  ? AppColors.red
                                  : AppColors.sub,
                            ),
                          ),
                        ),
                        if (hasCountdown)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _buildCountdownChip(day, dayCountdowns),
                          ),
                        for (var i = 0; i < maxShow; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _buildLessonChip(day, dayLessons[i]),
                          ),
                        if (dayLessons.length > maxShow)
                          Padding(
                            padding: const EdgeInsets.only(left: 2, top: 1),
                            child: Text(
                              '+${dayLessons.length - maxShow}',
                              style: const TextStyle(
                                  fontSize: 9, color: AppColors.sub),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownChip(DateTime day, List<CountdownMark> marks) {
    final first = marks.first;
    final label = marks.length > 1
        ? '${first.title} +${marks.length - 1}'
        : first.title;
    return InkWell(
      onTap: () => onDayTap(day),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(3, 1.5, 2, 1.5),
        decoration: BoxDecoration(
          color: first.color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(4),
          border: Border(left: BorderSide(color: first.color, width: 2)),
        ),
        child: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 8,
            height: 1.05,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildLessonChip(DateTime day, Lesson lesson) {
    final cancelled = lesson.isCancelled;
    final color = cancelled ? AppColors.grey : AppColors.fromHex(lesson.color);
    final students =
        lesson.studentIds.map((id) => studentNames[id] ?? '已移除学生').join('、');

    return InkWell(
      onTap: () => onDayTap(day),
      onLongPress: () => onLessonLongPress(lesson),
      child: Container(
        height: cancelled ? 42 : 36,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(3, 2, 2, 2),
        decoration: BoxDecoration(
          color: cancelled
              ? const Color(0xFFEDEFF3)
              : color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(4),
          border: Border(left: BorderSide(color: color, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              lesson.name,
              maxLines: cancelled ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8,
                height: 1.0,
                fontWeight: FontWeight.w700,
                color: cancelled ? AppColors.sub : AppColors.ink,
                decoration: cancelled ? TextDecoration.lineThrough : null,
              ),
            ),
            if (cancelled)
              Padding(
                padding: const EdgeInsets.only(top: 1.5),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDE1E8),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Text(
                    '已取消',
                    style: TextStyle(
                      fontSize: 7,
                      height: 1.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.sub,
                    ),
                  ),
                ),
              ),
            if (students.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: cancelled ? 1 : 0),
                child: Text(
                  students,
                  maxLines: cancelled ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 7.5,
                    height: 1.05,
                    color: AppColors.sub,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 日历下方的课程配色图例。
/// 每项限制最大宽度并让文字可省略，避免长名称把 Row 撑出 Wrap 造成右侧溢出。
class CalendarColorLegend extends StatelessWidget {
  final List<({String name, Color color})> items;

  const CalendarColorLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final item in items)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Flexible(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.sub),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
