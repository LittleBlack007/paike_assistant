import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
        onBack: () => context.go('/templates'),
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
  late final Set<int> _weekdays;
  late final Set<String> _studentIds;
  late String _start;
  late String _end;
  late String _color;
  bool _syncThisMonth = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.template;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _locationCtrl = TextEditingController(text: t?.location ?? '');
    _weekdays = <int>{...?t?.weekdays};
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
    final name = _nameCtrl.text.trim();
    final duration = DateUtilsX.durationMinutes(_start, _end);
    if (name.isEmpty) {
      showToast(context, '请填写课程名称');
      return;
    }
    if (_weekdays.isEmpty) {
      showToast(context, '请至少选择一个星期几');
      return;
    }
    if (duration <= 0) {
      showToast(context, '结束时间必须晚于开始时间');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(repositoryProvider);
    final saved = widget.template == null
        ? CourseTemplate.create(
            name: name,
            weekdays: _weekdays.toList()..sort(),
            startTime: _start,
            endTime: _end,
            location: _locationCtrl.text.trim(),
            color: _color,
            defaultStudentIds: _studentIds.toList(),
          )
        : widget.template!.copyWith(
            name: name,
            weekdays: _weekdays.toList()..sort(),
            startTime: _start,
            endTime: _end,
            location: _locationCtrl.text.trim(),
            color: _color,
            defaultStudentIds: _studentIds.toList(),
          );
    await repo.saveTemplate(saved);
    if (_syncThisMonth && widget.template != null) {
      await repo.syncTemplateToMonth(
        template: saved,
        month: DateUtilsX.monthKey(ref.read(selectedMonthProvider)),
      );
    }
    if (!mounted) return;
    refreshData(ref);
    showToast(context, _syncThisMonth ? '模板已保存并同步本月排课' : '模板已保存');
    context.go('/templates');
  }

  Future<void> _delete() async {
    final mode = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除课程模板',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text(
          '删除模板后，后续批量排课与快捷录入将不再包含该模板。\n'
          '历史排课记录默认保留，可选择同时移除本月由该模板生成的课程。',
          style: TextStyle(fontSize: 13, color: AppColors.sub, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'only'),
            child: const Text('仅删模板'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'with_month'),
            child: const Text('并移除本月课程',
                style: TextStyle(
                    color: AppColors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (mode == null || !mounted || widget.template == null) return;
    final repo = ref.read(repositoryProvider);
    if (mode == 'with_month') {
      await repo.deleteTemplateAndMonthLessons(
        templateId: widget.template!.id,
        month: DateUtilsX.monthKey(ref.read(selectedMonthProvider)),
      );
    } else {
      await repo.softDeleteTemplate(widget.template!.id);
    }
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '模板已删除');
    context.go('/templates');
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(allStudentsProvider).value ?? const <Student>[];
    final duration = DateUtilsX.durationMinutes(_start, _end);
    final editing = widget.template != null;

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              children: [
                SectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppInput(
                          label: '课程名称', controller: _nameCtrl, required: true),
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
                            ? '⏱ 上课时长：$duration 分钟（由开始/结束时间自动计算）'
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
                            subtitle: const Text('按新模板信息更新本月已生成的课程实例',
                                style: TextStyle(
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
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                if (editing) ...[
                  Expanded(
                    child: AppButton(
                      text: '删除模板',
                      style: AppButtonStyle.danger,
                      block: true,
                      onPressed: _saving ? null : _delete,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: AppButton(
                    text: _saving ? '保存中…' : '保存',
                    block: true,
                    onPressed: _saving ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
