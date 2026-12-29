import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class LessonDetailScreen extends ConsumerWidget {
  final String lessonId;

  const LessonDetailScreen({super.key, required this.lessonId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(lessonProvider(lessonId));
    return Scaffold(
      appBar: AppNavBar(
        title: '课程详情',
        onBack: () => popOrGo(context, '/calendar'),
        actions: [
          TextButton(
            onPressed: () async {
              final ok = await showConfirm(
                context,
                title: '删除整节课',
                message: '删除后该条排课记录将不可恢复；如需保留统计记录，请使用「整节取消」。',
                confirmText: '删除',
                danger: true,
              );
              if (!ok || !context.mounted) return;
              await ref.read(repositoryProvider).deleteLesson(lessonId);
              if (!context.mounted) return;
              refreshLesson(ref, lessonId);
              showToast(context, '已删除整节课');
              popOrGo(context, '/calendar');
            },
            child: const Text('删除',
                style: TextStyle(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (lesson) {
          if (lesson == null) return const EmptyHint('课程不存在或已删除');
          return LessonDetailForm(
            key: ValueKey('${lesson.id}-${lesson.updatedAt}'),
            lesson: lesson,
          );
        },
      ),
    );
  }
}

class LessonDetailForm extends ConsumerStatefulWidget {
  final Lesson lesson;

  const LessonDetailForm({super.key, required this.lesson});

  @override
  ConsumerState<LessonDetailForm> createState() => _LessonDetailFormState();
}

class _LessonDetailFormState extends ConsumerState<LessonDetailForm> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _locationCtrl;
  late String _dateKey;
  late String _start;
  late String _end;
  late List<String> _studentIds;
  late LessonStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final l = widget.lesson;
    _nameCtrl = TextEditingController(text: l.name);
    _locationCtrl = TextEditingController(text: l.location);
    _dateKey = l.date;
    _start = l.startTime;
    _end = l.endTime;
    _studentIds = List<String>.from(l.studentIds);
    _status = l.status;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final duration = DateUtilsX.durationMinutes(_start, _end);
    if (_nameCtrl.text.trim().isEmpty) {
      showToast(context, '课程名称不能为空');
      return;
    }
    if (duration <= 0) {
      showToast(context, '结束时间必须晚于开始时间');
      return;
    }
    setState(() => _saving = true);
    final updated = widget.lesson.copyWith(
      date: _dateKey,
      name: _nameCtrl.text.trim(),
      startTime: _start,
      endTime: _end,
      location: _locationCtrl.text.trim(),
      studentIds: _studentIds,
      status: _status,
    );
    await ref.read(repositoryProvider).saveLesson(updated);
    if (!mounted) return;
    ref.read(selectedMonthProvider.notifier).state =
        DateUtilsX.monthOf(DateUtilsX.parseDate(updated.date));
    refreshLesson(ref, updated.id);
    showToast(context, '已保存课程修改');
    popOrGo(context, '/calendar/day?date=${updated.date}');
  }

  void _openStudentPicker(List<Student> students) {
    showAppBottomSheet(
      context,
      title: '本节课学生',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: students.map((s) {
          final on = _studentIds.contains(s.id);
          return ChipToggle(
            label: s.isDeleted ? '${s.name}(已移除)' : s.name,
            selected: on,
            onTap: () => setState(
              () => on ? _studentIds.remove(s.id) : _studentIds.add(s.id),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(allStudentsProvider).value ?? const <Student>[];
    final studentMap = {for (final s in students) s.id: s.name};
    final duration = DateUtilsX.durationMinutes(_start, _end);
    final date = DateUtilsX.parseDate(_dateKey);

    return SafeArea(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          SectionCard(
            padding: const EdgeInsets.all(14),
            leftBorder: AppColors.fromHex(widget.lesson.color),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.lesson.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${DateUtilsX.monthLabel(date)}${date.day}日 · 周${DateUtilsX.weekdayLabel(date.weekday)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.sub),
                ),
              ],
            ),
          ),
          SectionCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateField(
                  label: '上课日期',
                  value: date,
                  onChanged: (d) =>
                      setState(() => _dateKey = DateUtilsX.dateKey(d)),
                ),
                AppInput(label: '课程名称', controller: _nameCtrl, required: true),
                Row(
                  children: [
                    Expanded(
                      child: TimeField(
                        label: '开始时间',
                        value: _start,
                        onChanged: (v) => setState(() => _start = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TimeField(
                        label: '结束时间',
                        value: _end,
                        onChanged: (v) => setState(() => _end = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                NoteCard(
                  duration > 0
                      ? '上课时长 $duration 分钟 · 由开始/结束时间自动计算'
                      : '结束时间需晚于开始时间',
                  fill: AppColors.primaryLight,
                  foreground:
                      duration > 0 ? AppColors.primaryDark : AppColors.red,
                ),
                AppInput(label: '上课地点', controller: _locationCtrl),
                const FieldLabel('本节课学生'),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    ..._studentIds.map((id) => ChipToggle(
                          label: '${studentMap[id] ?? '已移除学生'} ×',
                          selected: true,
                          selectedColor: AppColors.primaryDark,
                          onTap: () => setState(() => _studentIds.remove(id)),
                        )),
                    ChipToggle(
                      label: '＋ 添加',
                      selected: false,
                      onTap: () => _openStudentPicker(students),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppButton(
            text: _saving ? '保存中…' : '保存',
            block: true,
            onPressed: _saving ? null : _save,
          ),
          const SizedBox(height: 10),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _status == LessonStatus.cancelled,
                onChanged: (v) => setState(() =>
                    _status = v ? LessonStatus.cancelled : LessonStatus.normal),
                title: const Text('整节取消',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  _status == LessonStatus.cancelled
                      ? '已标记为取消，点击「保存」后生效'
                      : '开启后课程置灰并显示「已取消」标签，记录仍保留用于统计',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.sub),
                ),
              ),
            ),
          ),
          const NoteCard('「整节取消」开关需点击「保存」后生效；「删除」将彻底移除该排课。'),
        ],
      ),
    );
  }
}
