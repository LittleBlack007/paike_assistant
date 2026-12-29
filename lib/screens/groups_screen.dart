import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/widgets/common.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  final String? returnTo;

  const GroupsScreen({super.key, this.returnTo});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String? _validateName(String name, List<AppGroup> groups,
      {String? excludeId}) {
    if (name.isEmpty) return '请填写分组名称';
    if (groups.any((g) => g.id != excludeId && g.name == name)) {
      return '分组「$name」已存在';
    }
    return null;
  }

  Future<void> _add(List<AppGroup> groups) async {
    final name = _nameCtrl.text.trim();
    final error = _validateName(name, groups);
    if (error != null) {
      showToast(context, error);
      return;
    }
    await ref.read(repositoryProvider).saveGroup(AppGroup.create(name: name));
    if (!mounted) return;
    _nameCtrl.clear();
    refreshData(ref);
    showToast(context, '已新增分组「$name」');
  }

  Future<void> _rename(AppGroup group, List<AppGroup> groups) async {
    await showAppBottomSheet(
      context,
      title: '修改分组名称',
      child: _RenameGroupForm(
        group: group,
        groups: groups,
        onSave: (name) async {
          await ref.read(repositoryProvider).renameGroup(group.id, name);
          if (!mounted) return;
          refreshData(ref);
          showToast(context, '已修改为「$name」');
        },
      ),
    );
  }

  Future<void> _delete(AppGroup group) async {
    final ok = await showConfirm(
      context,
      title: '删除分组',
      message: '删除「${group.name}」后，原分组下的学生与课程模板将变为「未分组」，不会删除学生或课程。',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(repositoryProvider).deleteGroup(group.id);
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '已删除分组「${group.name}」');
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsProvider);
    final studentsAsync = ref.watch(allStudentsProvider);
    final templatesAsync = ref.watch(templatesProvider);
    final groups = groupsAsync.value ?? const <AppGroup>[];
    final students = studentsAsync.value ?? const <Student>[];
    final templates = templatesAsync.value ?? const <CourseTemplate>[];

    if ((groupsAsync.isLoading && !groupsAsync.hasValue) ||
        (studentsAsync.isLoading && !studentsAsync.hasValue) ||
        (templatesAsync.isLoading && !templatesAsync.hasValue)) {
      return Scaffold(
        appBar: AppNavBar(
          title: '分组管理',
          onBack: () => context
              .go(widget.returnTo == 'templates' ? '/templates' : '/students'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final studentCounts = <String, int>{};
    for (final s in students.where((s) => !s.isDeleted)) {
      if (s.groupId != null) {
        studentCounts[s.groupId!] = (studentCounts[s.groupId!] ?? 0) + 1;
      }
    }
    final templateCounts = <String, int>{};
    for (final t in templates) {
      if (t.groupId != null) {
        templateCounts[t.groupId!] = (templateCounts[t.groupId!] ?? 0) + 1;
      }
    }

    return Scaffold(
      appBar: AppNavBar(
        title: '分组管理',
        onBack: () => popOrGo(context,
            widget.returnTo == 'templates' ? '/templates' : '/students'),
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
                  const FieldLabel('新增分组'),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: '输入分组名称，如：钢琴班 / 启蒙班',
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    text: '新增分组',
                    icon: Icons.add,
                    block: true,
                    onPressed: () => _add(groups),
                  ),
                ],
              ),
            ),
            const FieldLabel('已有分组'),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: groups.isEmpty
                  ? const EmptyHint('暂无分组，可在上方新增', icon: Icons.folder_outlined)
                  : Column(
                      children: groups.map((g) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: const BoxDecoration(
                            color: AppColors.glassSurface,
                            border: Border(
                                bottom: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _rename(g, groups),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(g.name,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 2),
                                      Text(
                                          '${studentCounts[g.id] ?? 0} 名学生 · '
                                          '${templateCounts[g.id] ?? 0} 个模板',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.sub)),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    size: 18, color: AppColors.sub),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _rename(g, groups),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: AppColors.red),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _delete(g),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const NoteCard(
                '点击分组可修改名称，改名会自动同步到关联的学生与课程模板；删除分组仅解除关联，原学生与课程会变为「未分组」。'),
          ],
        ),
      ),
    );
  }
}

class _RenameGroupForm extends StatefulWidget {
  final AppGroup group;
  final List<AppGroup> groups;
  final Future<void> Function(String name) onSave;

  const _RenameGroupForm({
    required this.group,
    required this.groups,
    required this.onSave,
  });

  @override
  State<_RenameGroupForm> createState() => _RenameGroupFormState();
}

class _RenameGroupFormState extends State<_RenameGroupForm> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.group.name);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      showToast(context, '请填写分组名称');
      return;
    }
    if (widget.groups.any((g) => g.id != widget.group.id && g.name == name)) {
      showToast(context, '分组「$name」已存在');
      return;
    }
    setState(() => _saving = true);
    await widget.onSave(name);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppInput(label: '分组名称', controller: _ctrl, required: true),
        const SizedBox(height: 4),
        AppButton(
          text: _saving ? '保存中…' : '保存',
          block: true,
          onPressed: _saving ? null : _submit,
        ),
      ],
    );
  }
}
