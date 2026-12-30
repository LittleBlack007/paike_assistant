import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/widgets/common.dart';

class StudentFormScreen extends ConsumerWidget {
  final String? studentId;

  const StudentFormScreen({super.key, this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(allStudentsProvider).value ?? const <Student>[];
    Student? student;
    if (studentId != null) {
      for (final s in students) {
        if (s.id == studentId) {
          student = s;
          break;
        }
      }
    }
    return Scaffold(
      appBar: AppNavBar(
        title: student == null ? '新增学生' : '编辑学生',
        onBack: () => popOrGo(context, '/students'),
      ),
      body: StudentForm(
        key: ValueKey(student?.id ?? 'new'),
        student: student,
      ),
    );
  }
}

class StudentForm extends ConsumerStatefulWidget {
  final Student? student;

  const StudentForm({super.key, this.student});

  @override
  ConsumerState<StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends ConsumerState<StudentForm> {
  late final TextEditingController _nameCtrl;
  String? _groupId;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _noteCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.student?.name ?? '');
    _groupId = widget.student?.groupId;
    _phoneCtrl = TextEditingController(text: widget.student?.phone ?? '');
    _noteCtrl = TextEditingController(text: widget.student?.note ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showToast(context, '请填写学生姓名');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(repositoryProvider);
    final student = widget.student == null
        ? Student.create(
            name: name,
            groupId: _groupId,
            phone: _phoneCtrl.text.trim(),
            note: _noteCtrl.text.trim(),
          )
        : widget.student!.copyWith(
            name: name,
            groupId: _groupId,
            clearGroupId: _groupId == null || _groupId!.isEmpty,
            phone: _phoneCtrl.text.trim(),
            note: _noteCtrl.text.trim(),
          );
    try {
      await repo.saveStudent(student);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, '学生信息保存失败，请重试');
      return;
    }
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '已保存学生信息');
    popOrGo(context, '/students');
  }

  Future<void> _delete() async {
    final ok = await showConfirm(
      context,
      title: '删除学生',
      message: '删除后该学生将从学生列表移除并标记为「已移除学生」，历史排课记录仍保留，避免统计断档。',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !mounted || widget.student == null) return;
    await ref.read(repositoryProvider).softDeleteStudent(widget.student!.id);
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '已删除学生');
    popOrGo(context, '/students');
  }

  @override
  Widget build(BuildContext context) {
    final existing = ref.watch(allStudentsProvider).value ?? const <Student>[];
    final groups = ref.watch(groupsProvider).value ?? const <AppGroup>[];
    final name = _nameCtrl.text.trim();
    final duplicate = name.isNotEmpty &&
        existing.any((s) =>
            !s.isDeleted && s.name == name && s.id != widget.student?.id);

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
              children: [
                SectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppInput(
                        label: '学生姓名',
                        controller: _nameCtrl,
                        required: true,
                        hint: '支持中英文数字',
                        onChanged: (_) => setState(() {}),
                      ),
                      if (duplicate)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            '提示：已存在同名学生「$name」，请确认是否为同一人',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.amber),
                          ),
                        ),
                      GroupPicker(
                        groupId: _groupId,
                        groups: groups,
                        onChanged: (id) => setState(() => _groupId = id),
                      ),
                      AppInput(
                        label: '联系电话',
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        hint: '预留，方便联系家长',
                      ),
                      AppInput(
                        label: '备注',
                        controller: _noteCtrl,
                        maxLines: 3,
                        hint: '如：周二/四班、重点跟进',
                      ),
                    ],
                  ),
                ),
                const NoteCard('学生信息仅在本机保存；删除为软删除，历史统计不受影响。'),
              ],
            ),
          ),
          FormActionBar(
            deleteLabel: widget.student != null ? '删除' : null,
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
