import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/export_service.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref, bool excel) async {
    final monthKey = DateUtilsX.monthKey(ref.read(selectedMonthProvider));
    final stats = ScheduleService.computeStats(
      monthKey,
      ref.read(allLessonsProvider).value ?? const [],
      ref.read(allStudentsProvider).value ?? const <Student>[],
    );
    final path = excel
        ? await ExportService.exportExcel(stats)
        : await ExportService.exportCsv(stats);
    if (!context.mounted) return;
    showToast(context, '已导出：${path.split(Platform.pathSeparator).last}');
    await ExportService.shareFile(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final monthKey = DateUtilsX.monthKey(month);
    final allLessonsAsync = ref.watch(allLessonsProvider);
    final allStudentsAsync = ref.watch(allStudentsProvider);
    final stats = ScheduleService.computeStats(
      monthKey,
      allLessonsAsync.value ?? const [],
      allStudentsAsync.value ?? const <Student>[],
    );
    final templates = ref.watch(allTemplatesProvider).value ?? const [];
    final courseColors = {for (final t in templates) t.name: t.color};
    final studentNames = {for (final s in stats.students) s.id: s.name};
    final maxCourse =
        stats.byCourse.values.fold<int>(0, (a, b) => a > b ? a : b);

    if ((allLessonsAsync.isLoading && !allLessonsAsync.hasValue) ||
        (allStudentsAsync.isLoading && !allStudentsAsync.hasValue)) {
      return Scaffold(
        appBar: AppNavBar(
          title: '月度统计',
          onBack: () => popOrGo(context, '/calendar'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppNavBar(
        title: '月度统计',
        onBack: () => popOrGo(context, '/calendar'),
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => ref
                      .read(selectedMonthProvider.notifier)
                      .state = DateUtilsX.addMonths(month, -1),
                ),
                Text(DateUtilsX.monthLabel(month),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => ref
                      .read(selectedMonthProvider.notifier)
                      .state = DateUtilsX.addMonths(month, 1),
                ),
              ],
            ),
            Row(
              children: [
                _StatCell(value: '${stats.totalSessions}', label: '总课次'),
                const SizedBox(width: 8),
                _StatCell(value: '${stats.studentCount}', label: '学生数'),
                const SizedBox(width: 8),
                _StatCell(value: '${stats.cancelledCount}', label: '取消'),
              ],
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('按课程统计',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  ...stats.byCourse.entries.map((e) {
                    final colorHex = courseColors[e.key];
                    final color = colorHex == null
                        ? AppColors.primary
                        : AppColors.fromHex(colorHex);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(e.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12)),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: maxCourse == 0 ? 0 : e.value / maxCourse,
                              minHeight: 10,
                              backgroundColor: const Color(0xFFEEF0F6),
                              color: color,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 26,
                            child: Text('${e.value}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            SectionCard(
              padding: const EdgeInsets.all(0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 14, 14, 6),
                    child: Text('按学生统计',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                  if (stats.byStudent.isEmpty)
                    const EmptyHint('本月暂无上课记录')
                  else
                    ...stats.byStudent.entries.map((e) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: const BoxDecoration(
                            border: Border(
                                bottom: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  studentNames[e.key] ?? '已移除学生',
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('${e.value}节',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primaryDark)),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: '导出 Excel',
                    style: AppButtonStyle.outline,
                    onPressed: () => _export(context, ref, true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    text: '导出 CSV',
                    onPressed: () => _export(context, ref, false),
                  ),
                ),
              ],
            ),
            const NoteCard('统计基于本机排课记录实时汇总；「已取消」课程保留记录但不计入上课课次。'),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String label;

  const _StatCell({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.sub)),
          ],
        ),
      ),
    );
  }
}
