import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';
import 'package:paike_assistant/widgets/lesson_tile.dart';

class DayLessonsScreen extends ConsumerWidget {
  final String? dateKey;

  const DayLessonsScreen({super.key, this.dateKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = dateKey ?? DateUtilsX.dateKey(DateTime.now());
    final date = DateUtilsX.parseDate(key);
    final lessons = ref.watch(lessonsProvider(DateUtilsX.monthKey(date))).value ?? const <Lesson>[];
    final studentsAsync = ref.watch(allStudentsProvider);
    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final dayLessons = lessons.where((l) => l.date == key).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    Future<void> delete(Lesson lesson) async {
      final ok = await showConfirm(
        context,
        title: '删除课程',
        message: '确定删除 ${lesson.startTime}「${lesson.name}」吗？',
        confirmText: '删除',
        danger: true,
      );
      if (!ok || !context.mounted) return;
      await ref.read(repositoryProvider).deleteLesson(lesson.id);
      if (!context.mounted) return;
      refreshData(ref);
      showToast(context, '已删除课程');
    }

    return Scaffold(
      appBar: AppNavBar(
        title: '${DateUtilsX.dayLabel(date)} 课表',
        onBack: () => context.go('/calendar'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: dayLessons.isEmpty
                    ? [const EmptyHint('当天暂无课程，点击下方按钮添加')]
                    : dayLessons
                        .map((l) => LessonTile(
                              lesson: l,
                              studentNames: studentNames,
                              onTap: () => context.go('/calendar/lesson/${l.id}'),
                              onLongPress: () => delete(l),
                            ))
                        .toList(),
              ),
            ),
            const SizedBox(height: 14),
            AppButton(
              text: '＋ 添加课程',
              block: true,
              onPressed: () => context.go('/calendar/add?date=$key'),
            ),
            const NoteCard('点课程进入详情，可改时间/地点、增删学生或整节取消；长按课程可快捷删除。'),
          ],
        ),
      ),
    );
  }
}
