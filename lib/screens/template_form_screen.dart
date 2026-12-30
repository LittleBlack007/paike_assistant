import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class TemplateFormScreen extends ConsumerWidget {
  final String? templateId;

  const TemplateFormScreen({super.key, this.templateId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates =
        ref.watch(allTemplatesProvider).value ?? const <CourseTemplate>[];
    CourseTemplate? template;
    for (final t in templates) {
      if (t.id == templateId) {
        template = t;
        break;
      }
    }
    return Scaffold(
      appBar: AppNavBar(
        title: template == null ? '新增课程模板' : '编辑课程模板',
        onBack: () => popOrGo(context, '/templates'),
      ),
      body: TemplateForm(
        key: ValueKey(template?.id ?? 'new'),
        template: template,
      ),
    );
  }
}

class TemplateForm extends ConsumerStatefulWidget {
  final CourseTemplate? template;

  const TemplateForm({super.key, this.template});

  @override
  ConsumerState<TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends ConsumerState<TemplateForm> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _locationCtrl;
  late final Set<String> _studentIds;
  late String _start;
  late String _end;
  late String _color;
  bool _syncThisMonth = false;
  bool _saving = false;

  // 热重载可能复用旧 State，新增字段采用懒初始化避免未初始化异常
  String? _groupIdValue;
  TemplateRepeatMode? _repeatModeValue;
  Set<int>? _weekdaysValue;
  Set<String>? _specificDatesValue;
  DateTime? _datePickerAnchorValue;

  // 空字符串表示「未分组」，避免热重载回退到模板原分组
  String get _groupId => _groupIdValue ?? widget.template?.groupId ?? '';
  TemplateRepeatMode get _repeatMode => _repeatModeValue ??=
      widget.template?.repeatMode ?? TemplateRepeatMode.weekly;
  Set<int> get _weekdays =>
      _weekdaysValue ??= <int>{...?widget.template?.weekdays};
  Set<String> get _specificDates =>
      _specificDatesValue ??= <String>{...?widget.template?.specificDates};
  DateTime get _datePickerAnchor => _datePickerAnchorValue ??= () {
        final sorted = _specificDates.toList()..sort();
        return sorted.isEmpty
            ? DateUtilsX.monthOf(DateTime.now())
            : DateUtilsX.parseDate(sorted.last).add(const Duration(days: 1));
      }();

  @override
  void initState() {
    super.initState();
    final t = widget.template;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _locationCtrl = TextEditingController(text: t?.location ?? '');
    _groupIdValue = t?.groupId;
    _repeatModeValue = t?.repeatMode ?? TemplateRepeatMode.weekly;
    _weekdaysValue = <int>{...?t?.weekdays};
    _specificDatesValue = <String>{...?t?.specificDates};
    final sortedDates = _specificDates.toList()..sort();
    _datePickerAnchorValue = sortedDates.isEmpty
        ? DateUtilsX.monthOf(DateTime.now())
        : DateUtilsX.parseDate(sortedDates.last).add(const Duration(days: 1));
    _studentIds = <String>{...?t?.defaultStudentIds};
    _start = t?.startTime ?? '14:00';
    _end = t?.endTime ?? '15:00';
    _color = t?.color ?? AppColors.hexOf(AppColors.primary);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    final duration = DateUtilsX.durationMinutes(_start, _end);
    if (name.isEmpty) {
      showToast(context, '请填写课程名称');
      return;
    }
    if (_repeatMode == TemplateRepeatMode.weekly && _weekdays.isEmpty) {
      showToast(context, '请至少选择一个星期几');
      return;
    }
    if (_repeatMode == TemplateRepeatMode.specificDates &&
        _specificDates.isEmpty) {
      showToast(context, '请至少选择一个上课日期');
      return;
    }
    if (duration <= 0) {
      showToast(context, '结束时间必须晚于开始时间');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(repositoryProvider);
    final weekdays = _weekdays.toList()..sort();
    final specificDates = _specificDates.toList()..sort();
    final saved = widget.template == null
        ? CourseTemplate.create(
            name: name,
            groupId: _groupId.isEmpty ? null : _groupId,
            repeatMode: _repeatMode,
            weekdays: weekdays,
            specificDates: specificDates,
            startTime: _start,
            endTime: _end,
            location: _locationCtrl.text.trim(),
            color: _color,
            defaultStudentIds: _studentIds.toList(),
          )
        : widget.template!.copyWith(
            name: name,
            groupId: _groupId.isEmpty ? null : _groupId,
            clearGroupId: _groupId.isEmpty,
            repeatMode: _repeatMode,
            weekdays: weekdays,
            specificDates: specificDates,
            startTime: _start,
            endTime: _end,
            location: _locationCtrl.text.trim(),
            color: _color,
            defaultStudentIds: _studentIds.toList(),
          );
    final sync = _syncThisMonth && widget.template != null;
    try {
      if (sync) {
        await repo.syncTemplateToMonth(
          template: saved,
          month: DateUtilsX.monthKey(ref.read(selectedMonthProvider)),
        );
      } else {
        await repo.saveTemplate(saved);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, '模板保存失败，原数据已保留，请重试');
      return;
    }
    if (!mounted) return;
    refreshData(ref);
    showToast(context, sync ? '模板已保存并同步本月排课' : '模板已保存');
    popOrGo(context, '/templates');
  }

  Future<void> _delete() async {
    var alsoDeleteMonth = false;
    final month = ref.read(selectedMonthProvider);
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => CupertinoAlertDialog(
          title: const Text('删除课程模板',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          content: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '删除模板后，历史排课记录默认保留。勾选下方选项也会删除${DateUtilsX.monthLabel(month)}关联的全部课程。',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.sub, height: 1.4),
                ),
                const SizedBox(height: 12),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  onPressed: () =>
                      setDialogState(() => alsoDeleteMonth = !alsoDeleteMonth),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: alsoDeleteMonth
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: alsoDeleteMonth
                              ? null
                              : Border.all(color: AppColors.grey, width: 1.5),
                        ),
                        child: alsoDeleteMonth
                            ? const Icon(AppIcons.checkMark,
                                size: 14, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('同时删除本月课程',
                            style: TextStyle(
                                fontSize: 13.5, color: AppColors.ink)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('删除模板'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted || widget.template == null) return;
    final repo = ref.read(repositoryProvider);
    if (alsoDeleteMonth) {
      await repo.deleteTemplateAndMonthLessons(
        templateId: widget.template!.id,
        month: DateUtilsX.monthKey(month),
      );
    } else {
      await repo.softDeleteTemplate(widget.template!.id);
    }
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '模板已删除');
    popOrGo(context, '/templates');
  }

  Widget _modeTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? Colors.white : AppColors.sub,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(allStudentsProvider).value ?? const <Student>[];
    final groups = ref.watch(groupsProvider).value ?? const <AppGroup>[];
    final duration = DateUtilsX.durationMinutes(_start, _end);
    final editing = widget.template != null;
    final month = ref.watch(selectedMonthProvider);

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              children: [
                SectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppInput(
                          label: '课程名称', controller: _nameCtrl, required: true),
                      GroupPicker(
                        groupId: _groupId.isEmpty ? null : _groupId,
                        groups: groups,
                        onChanged: (id) =>
                            setState(() => _groupIdValue = id ?? ''),
                      ),
                      const FieldLabel('排课方式', required: true),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            _modeTab(
                              '按星期几重复',
                              _repeatMode == TemplateRepeatMode.weekly,
                              () => setState(() =>
                                  _repeatModeValue = TemplateRepeatMode.weekly),
                            ),
                            _modeTab(
                              '指定某一天',
                              _repeatMode == TemplateRepeatMode.specificDates,
                              () => setState(() => _repeatModeValue =
                                  TemplateRepeatMode.specificDates),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_repeatMode == TemplateRepeatMode.weekly) ...[
                        const FieldLabel('星期几（可多选）', required: true),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(7, (i) {
                            final w = i + 1;
                            return ChipToggle(
                              label: '周${DateUtilsX.weekNames[w]}',
                              selected: _weekdays.contains(w),
                              onTap: () => setState(
                                () => _weekdays.contains(w)
                                    ? _weekdays.remove(w)
                                    : _weekdays.add(w),
                              ),
                            );
                          }),
                        ),
                      ] else ...[
                        const FieldLabel('上课日期（可多选）', required: true),
                        InkWell(
                          onTap: () async {
                            final picked = await showAppDatePicker(
                              context,
                              initialDate: _datePickerAnchor,
                              title: '选择上课日期',
                            );
                            if (picked != null && mounted) {
                              setState(() {
                                _specificDates.add(DateUtilsX.dateKey(picked));
                                _datePickerAnchorValue =
                                    picked.add(const Duration(days: 1));
                              });
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: InputDecorator(
                            decoration: const InputDecoration(),
                            child: Row(
                              children: [
                                const Icon(AppIcons.event,
                                    size: 16, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  _specificDates.isEmpty
                                      ? '点击选择上课日期'
                                      : '继续添加日期（已选 ${_specificDates.length} 天）',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children:
                              (_specificDates.toList()..sort()).map((key) {
                            return ChipToggle(
                              label: '${CourseTemplate.dateLabelOf(key)} ×',
                              selected: true,
                              onTap: () =>
                                  setState(() => _specificDates.remove(key)),
                            );
                          }).toList(),
                        ),
                        NoteCard(_specificDates.isEmpty
                            ? '点击上方日期栏选择某一天，可添加多个日期；仅在这些日期排课，不按周重复。'
                            : '已选 ${_specificDates.length} 个日期，批量排课与同步本月仅按这些日期生成课程。'),
                      ],
                      const SizedBox(height: 14),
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
                            ? '上课时长：$duration 分钟（由开始/结束时间自动计算）'
                            : '结束时间需晚于开始时间',
                        fill: AppColors.primaryLight,
                        foreground: duration > 0
                            ? AppColors.primaryDark
                            : AppColors.red,
                      ),
                      AppInput(label: '上课地点', controller: _locationCtrl),
                      const FieldLabel('默认学生（预选）'),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: students
                            .where((s) => !s.isDeleted)
                            .map((s) => ChipToggle(
                                  label: s.name,
                                  selected: _studentIds.contains(s.id),
                                  onTap: () => setState(
                                    () => _studentIds.contains(s.id)
                                        ? _studentIds.remove(s.id)
                                        : _studentIds.add(s.id),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('日历色块颜色'),
                      Row(
                        children: AppColors.palette.map((c) {
                          final hex = AppColors.hexOf(c);
                          final active = _color.toUpperCase() == hex;
                          return GestureDetector(
                            onTap: () => setState(() => _color = hex),
                            child: Container(
                              width: 28,
                              height: 28,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: active
                                    ? Border.all(color: AppColors.ink, width: 2)
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (editing) ...[
                        const SizedBox(height: 14),
                        Material(
                          color: Colors.transparent,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _syncThisMonth,
                            onChanged: (v) =>
                                setState(() => _syncThisMonth = v ?? false),
                            title: const Text('同步更新本月排课',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                '更新${DateUtilsX.monthLabel(month)}已生成的排课，移除不再匹配的日期，保留手动录入和已取消的课程。',
                                style: const TextStyle(
                                    fontSize: 11.5, color: AppColors.sub)),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          FormActionBar(
            deleteLabel: editing ? '删除' : null,
            onDelete: _delete,
            saveLabel: _saving ? '保存中…' : '保存',
            onSave: _save,
            enabled: !_saving,
          ),
        ],
      ),
    );
  }
}
