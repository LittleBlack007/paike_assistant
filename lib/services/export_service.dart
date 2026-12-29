import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/services/mini_xlsx.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportService {
  static Future<String> _write(String name, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  static String sourceLabel(LessonSource source) {
    switch (source) {
      case LessonSource.manual:
        return '单日录入';
      case LessonSource.batch:
        return '批量排课';
      case LessonSource.copyLastMonth:
        return '复制上月';
    }
  }

  static List<List<Object?>> summaryRows(LessonStats stats) {
    return [
      ['月度统计', stats.month],
      ['总课次', stats.totalSessions],
      ['上课学生数', stats.studentCount],
      ['已取消', stats.cancelledCount],
      [],
      ['按课程统计', '课次'],
      ...stats.byCourse.entries.map((e) => [e.key, e.value]),
      [],
      ['按学生统计', '课次'],
      ...stats.byStudent.entries.map((e) {
        final name = stats.students
                .where((s) => s.id == e.key)
                .map((s) => s.name)
                .firstOrNull ??
            '已移除学生';
        return [name, e.value];
      }),
    ];
  }

  static List<List<Object?>> detailRows(LessonStats stats) {
    final studentMap = {for (final s in stats.students) s.id: s.name};
    final rows = <List<Object?>>[
      ['日期', '星期', '课程', '开始时间', '结束时间', '时长(分钟)', '地点', '学生', '状态', '来源'],
    ];
    for (final l in stats.lessons) {
      final d = DateUtilsX.parseDate(l.date);
      rows.add([
        l.date,
        '周${DateUtilsX.weekdayLabel(d.weekday)}',
        l.name,
        l.startTime,
        l.endTime,
        l.durationMinutes,
        l.location,
        l.studentIds.map((id) => studentMap[id] ?? '已移除学生').join('、'),
        l.isCancelled ? '已取消' : '正常',
        sourceLabel(l.source),
      ]);
    }
    return rows;
  }

  static List<List<Object?>> allRows(LessonStats stats) => [
        ...summaryRows(stats),
        [],
        ...detailRows(stats),
      ];

  static String _csvCell(Object? value) {
    final s = value?.toString() ?? '';
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static Future<String> exportCsv(LessonStats stats) async {
    final lines =
        allRows(stats).map((row) => row.map(_csvCell).join(',')).join('\r\n');
    return _write('排课记录_${stats.month}.csv', utf8.encode('\uFEFF$lines'));
  }

  static Future<String> exportExcel(LessonStats stats) async {
    final bytes =
        MiniXlsx.build(allRows(stats), sheetName: '排课记录_${stats.month}');
    return _write('排课记录_${stats.month}.xlsx', bytes);
  }

  static Future<String> exportBackup(AppRepository repo) async {
    final snapshot = await repo.exportSnapshot();
    final json = const JsonEncoder.withIndent('  ').convert(snapshot);
    return _write(
        '排课备份_${DateUtilsX.dateKey(DateTime.now())}.json', utf8.encode(json));
  }

  static Future<bool> importBackup(AppRepository repo) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return false;
    final content = await File(result.files.single.path!).readAsString();
    final decoded = jsonDecode(content) as Map<String, Object?>;
    await repo.restoreSnapshot(decoded);
    return true;
  }

  static Future<void> shareFile(String path) {
    return Share.shareXFiles([XFile(path)], text: '排课导出数据');
  }
}
