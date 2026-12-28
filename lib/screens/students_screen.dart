import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  final Set<String> _removedIds = <String>{};
  String _selectedGroup = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteStudent(Student s) async {
    setState(() => _removedIds.add(s.id));
    await ref.read(repositoryProvider).softDeleteStudent(s.id);
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '已删除学生');
  }

  Widget _studentRow(
    Student s,
    List<Lesson> monthLessons,
    Map<String, String> templateNames,
    Map<String, String> groupNames,
  ) {
    final attended = monthLessons
        .where((l) => !l.isCancelled && l.studentIds.contains(s.id))
        .toList();
    final courseName = attended.isEmpty
        ? '本月暂无排课'
        : '本月已上 ${attended.length} 节 · ${templateNames[attended.first.templateId] ?? attended.first.name}';
    final group = s.groupId == null ? '' : groupNames[s.groupId] ?? '';
    return SwipeDeleteRow(
      key: ValueKey('student-${s.id}'),
      onDelete: () => _deleteStudent(s),
      child: InkWell(
        onTap: () => context.go('/students/form?id=${s.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                margin: const EdgeInsets.only(right: 11),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  s.name.isEmpty ? '?' : s.name[0],
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (group.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          GroupTag(group),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(courseName,
                        style: const TextStyle(fontSize: 12, color: AppColors.sub)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 18, color: Color(0xFFC2C7D4)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim();
    final students = ref.watch(studentsProvider).value ?? const <Student>[];
    final monthKey = DateUtilsX.monthKey(ref.watch(selectedMonthProvider));
    final monthLessons =
        ref.watch(lessonsProvider(monthKey)).value ?? const <Lesson>[];
    final templates = ref.watch(allTemplatesProvider).value ?? const [];
    final templateNames = {for (final t in templates) t.id: t.name};
    final groups = ref.watch(groupsProvider).value ?? const <AppGroup>[];
    final groupNames = {for (final g in groups) g.id: g.name};

    final activeStudents =
        students.where((s) => !_removedIds.contains(s.id)).toList();
    final hasUngrouped =
        activeStudents.any((s) => s.groupId == null || s.groupId!.isEmpty);
    final filtered = activeStudents
        .where((s) =>
            matchesGroupFilter(s.groupId, _selectedGroup) &&
            (query.isEmpty || s.name.contains(query)))
        .toList();

    final showSections = _selectedGroup.isEmpty;
    final sections = <MapEntry<String, List<Student>>>[];
    if (showSections) {
      for (final g in groups) {
        final items = filtered.where((s) => s.groupId == g.id).toList();
        if (items.isNotEmpty) sections.add(MapEntry(g.name, items));
      }
      final ungrouped = filtered
          .where((s) => s.groupId == null || s.groupId!.isEmpty)
          .toList();
      if (ungrouped.isNotEmpty) sections.add(MapEntry('未分组', ungrouped));
    } else {
      sections.add(MapEntry(
          _selectedGroup == kUngroupedGroup
              ? '未分组'
              : groupNames[_selectedGroup] ?? '已删除分组',
          filtered));
    }

    return Scaffold(
      appBar: AppNavBar(
        title: '学生管理',
        onBack: () => context.go('/calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined, size: 21),
            tooltip: '管理分组',
            onPressed: () => context.go('/students/groups'),
          ),
          TextButton(
            onPressed: () => context.go('/students/form'),
            child: const Text('＋新增', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '🔍 搜索学生姓名',
                prefixIcon: Icon(Icons.search, size: 20, color: AppColors.sub),
              ),
            ),
            const SizedBox(height: 10),
            GroupFilterBar(
              groups: groups,
              hasUngrouped: hasUngrouped,
              selected: _selectedGroup,
              onChanged: (g) => setState(() => _selectedGroup = g),
            ),
            if (filtered.isEmpty)
              const EmptyHint('没有找到学生', icon: Icons.person_search)
            else
              ...sections.map((section) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showSections)
                        GroupSectionHeader(
                            title: section.key,
                            count: section.value.length,
                            unit: '人'),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          children: section.value
                              .map((s) => _studentRow(
                                  s, monthLessons, templateNames, groupNames))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  )),
            const NoteCard(
                '可在新增/编辑学生时选择分组，右上角文件夹图标可管理分组。从右向左滑动学生行可直接删除；历史排课与统计记录保留，学生仅标记「已移除」。'),
          ],
        ),
      ),
    );
  }
}
