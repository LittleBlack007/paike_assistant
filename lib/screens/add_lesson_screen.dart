import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class AddLessonScreen extends ConsumerStatefulWidget {
  final String? dateKey;

  const AddLessonScreen({super.key, this.dateKey});

  @override
  ConsumerState<AddLessonScreen> createState() => _AddLessonScreenState();
}

class _AddLessonScreenState extends ConsumerState<AddLessonScreen> {
  CourseTemplate? _template;
  bool _formMode = false;
  bool _saving = false;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _locationCtrl;
  late String _dateKey;
  String _start = '14:00';
  String _end = '15:00';
  String _color = AppColors.hexOf(AppColors.primary);
  List<String> _studentIds = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _locationCtrl = TextEditingController();
    _dateKey = widget.dateKey ?? DateUtilsX.dateKey(DateTime.now());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  void _enterForm(CourseTemplate? template) {
    setState(() {
      _template = template;
      _formMode = true;
      _nameCtrl.text = template?.name ?? '';
      _locationCtrl.text = template?.location ?? '';
      _start = template?.startTime ?? '14:00';
      _end = template?.endTime ?? '15:00';
      _color = template?.color ?? AppColors.hexOf(AppColors.primary);
      _studentIds = List<String>.from(template?.defaultStudentIds ?? const []);
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final duration = DateUtilsX.durationMinutes(_start, _end);
    if (name.isEmpty) {
      showToast(context, '请填写课程名称');
      return;
    }
    if (duration <= 0) {
      showToast(context, '结束时间必须晚于开始时间');
      return;
    }
    setState(() => _saving = true);
    final key = _dateKey;
    final lesson = Lesson.create(
      date: key,
      templateId: _template?.id,
      name: name,
      startTime: _start,
      endTime: _end,
      location: _locationCtrl.text.trim(),
      color: _color,
      studentIds: _studentIds,
      source: LessonSource.manual,
    );
    await ref.read(repositoryProvider).saveLesson(lesson);
    if (!mounted) return;
    refreshData(ref);
    ref.read(selectedMonthProvider.notifier).state =
        DateUtilsX.monthOf(DateUtilsX.parseDate(key));
    showToast(context, '排课已保存');
    popOrGo(context, '/calendar/day?date=$key');
  }

  void _openStudentPicker(List<Student> students) {
    showAppBottomSheet(
      context,
      title: '选择本节课学生',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: students.where((s) => !s.isDeleted).map((s) {
          final on = _studentIds.contains(s.id);
          return ChipToggle(
            label: s.name,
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
    final templates =
        ref.watch(templatesProvider).value ?? const <CourseTemplate>[];
    final students = ref.watch(allStudentsProvider).value ?? const <Student>[];
    final studentMap = {for (final s in students) s.id: s.name};
    final groupMap = {
      for (final g in ref.watch(groupsProvider).value ?? const <AppGroup>[])
        g.id: g.name
    };
    final selectedDate = DateUtilsX.parseDate(_dateKey);
    final selectedDateLabel =
        '${DateUtilsX.monthLabel(selectedDate)}${selectedDate.day}日 周${DateUtilsX.weekdayLabel(selectedDate.weekday)}';

    if (!_formMode) {
      return Scaffold(
        appBar: AppNavBar(
          title: '添加课程 · 选模板',
          onBack: () => popOrGo(context, '/calendar/day?date=$_dateKey'),
          actions: [
            TextButton(
              onPressed: () => _enterForm(null),
              child: const Text('手动新建', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
            children: [
              SectionCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
                child: DateField(
                  label: '上课日期',
                  value: selectedDate,
                  onChanged: (d) =>
                      setState(() => _dateKey = DateUtilsX.dateKey(d)),
                ),
              ),
              NoteCard(
                  '已选 $selectedDateLabel，可点击上方「上课日期」单独选择任意一天；选定模板后还可继续调整时间、地点与默认学生。'),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: templates.isEmpty
                      ? [const EmptyHint('暂无课程模板，可先「手动新建」或到课程页创建模板')]
                      : templates.map((t) {
                          return InkWell(
                            onTap: () => _enterForm(t),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: const BoxDecoration(
                                color: AppColors.glassSurface,
                                border: Border(
                                    bottom: BorderSide(color: AppColors.line)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    margin: const EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.fromHex(t.color),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t.name,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${t.groupId == null || groupMap[t.groupId] == null ? '' : '${groupMap[t.groupId]} · '}'
                                          '${t.repeatModeLabel}：${t.scheduleText} · ${t.startTime}–${t.endTime} · ${t.durationMinutes}min',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.sub),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Text('选用 ›',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.primary)),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final duration = DateUtilsX.durationMinutes(_start, _end);
    return Scaffold(
      appBar: AppNavBar(
        title: _template == null ? '手动新建课程' : '单日录入 · 确认',
        onBack: () => setState(() => _formMode = false),
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DateField(
                    label: '上课日期',
                    value: selectedDate,
                    onChanged: (d) =>
                        setState(() => _dateKey = DateUtilsX.dateKey(d)),
                  ),
                  AppInput(
                      label: '课程名称', controller: _nameCtrl, required: true),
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
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      duration > 0
                          ? '上课时长 $duration 分钟（由开始/结束时间自动计算）'
                          : '结束时间需晚于开始时间',
                      style: TextStyle(
                        fontSize: 12,
                        color: duration > 0
                            ? AppColors.primaryDark
                            : AppColors.red,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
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
          ],
        ),
      ),
    );
  }
}
