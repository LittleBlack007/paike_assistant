import 'package:flutter/material.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';

class CalendarView extends StatelessWidget {
  final DateTime month;
  final List<Lesson> lessons;
  final Map<String, String> studentNames;
  final List<String> filterTemplateIds;
  final ValueChanged<DateTime> onDayTap;
  final ValueChanged<Lesson> onLessonLongPress;

  const CalendarView({
    super.key,
    required this.month,
    required this.lessons,
    this.studentNames = const {},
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
              final dayLessons =
                  byDate[DateUtilsX.dateKey(day)] ?? const <Lesson>[];
              final maxShow = dayLessons.length > 2 ? 2 : dayLessons.length;

              return Opacity(
                opacity: inMonth ? 1 : 0.38,
                child: GestureDetector(
                  onTap: () => onDayTap(day),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: isToday ? AppColors.primary : Colors.transparent,
                        width: isToday ? 1.2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 2),
                          child: Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color:
                                  isToday ? AppColors.primary : AppColors.ink,
                            ),
                          ),
                        ),
                        for (var i = 0; i < maxShow; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _buildLessonChip(day, dayLessons[i]),
                          ),
                        if (dayLessons.length > 2)
                          Padding(
                            padding: const EdgeInsets.only(left: 2, top: 1),
                            child: Text(
                              '+${dayLessons.length - 2}',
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
