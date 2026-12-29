import 'package:flutter/material.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/theme/app_theme.dart';

class LessonTile extends StatelessWidget {
  final Lesson lesson;
  final Map<String, String> studentNames;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final String? datePrefix;

  const LessonTile({
    super.key,
    required this.lesson,
    required this.studentNames,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.datePrefix,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor =
        lesson.isCancelled ? AppColors.grey : AppColors.fromHex(lesson.color);
    final detail =
        '${lesson.startTime}–${lesson.endTime} · ${lesson.durationMinutes}min'
        '${lesson.location.isEmpty ? '' : ' · ${lesson.location}'}';
    final students =
        lesson.studentIds.map((id) => studentNames[id] ?? '已移除学生').join('、');

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: const BoxDecoration(
          color: AppColors.glassSurface,
          border: Border(bottom: BorderSide(color: AppColors.line, width: 1)),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 10),
              decoration:
                  BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    datePrefix == null
                        ? lesson.name
                        : '$datePrefix ${lesson.name}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: lesson.isCancelled ? AppColors.sub : AppColors.ink,
                      decoration: lesson.isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(detail,
                      style:
                          const TextStyle(fontSize: 12, color: AppColors.sub)),
                  if (students.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(students,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.sub)),
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (lesson.isCancelled)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF0F4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('已取消',
                    style: TextStyle(fontSize: 11, color: AppColors.sub)),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${lesson.studentIds.length}人',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.primaryDark),
                ),
              ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFFC2C7D4)),
          ],
        ),
      ),
    );
  }
}
