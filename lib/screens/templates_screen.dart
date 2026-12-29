import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/widgets/common.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  final Set<String> _removedIds = <String>{};
  String _selectedGroup = '';

  Future<void> _deleteTemplate(CourseTemplate t) async {
    final ok = await showConfirm(
      context,
      title: '删除课程模板',
      message: '删除「${t.name}」后将不再出现在快捷录入和批量排课中，历史排课记录仍会保留。',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _removedIds.add(t.id));
    await ref.read(repositoryProvider).softDeleteTemplate(t.id);
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '模板已删除');
  }

  Widget _templateRow(
    CourseTemplate t,
    Map<String, String> studentNames,
    Map<String, String> groupNames,
  ) {
    final defaultStudents =
        t.defaultStudentIds.map((id) => studentNames[id] ?? '已移除学生').join('、');
    final group = t.groupId == null ? '' : groupNames[t.groupId] ?? '';
    return SwipeDeleteRow(
      key: ValueKey('template-${t.id}'),
      onDelete: () => _deleteTemplate(t),
      child: InkWell(
        onTap: () => context.push('/templates/form?id=${t.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.glassSurface,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: AppColors.fromHex(t.color),
                  shape: BoxShape.circle,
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
                            t.name,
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
                    Text(
                      '${t.repeatModeLabel}：${t.scheduleText} · ${t.startTime}–${t.endTime}'
                      ' · ${t.durationMinutes}min · 默认${t.defaultStudentIds.length}人',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 12, color: AppColors.sub),
                    ),
                    if (defaultStudents.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '学生：$defaultStudents',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.primaryDark),
                        ),
                      ),
                  ],
                ),
              ),
              const Text('编辑 ›',
                  style: TextStyle(fontSize: 12, color: AppColors.primary)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(templatesProvider);
    final templates = (templatesAsync.value ?? const <CourseTemplate>[])
        .where((t) => !_removedIds.contains(t.id))
        .toList();
    final studentsAsync = ref.watch(allStudentsProvider);
    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };
    final groups = ref.watch(groupsProvider).value ?? const <AppGroup>[];
    final groupNames = {for (final g in groups) g.id: g.name};

    if (templatesAsync.isLoading && !templatesAsync.hasValue) {
      return Scaffold(
        appBar: AppNavBar(
          title: '课程模板',
          onBack: () => popOrGo(context, '/calendar'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final hasUngrouped =
        templates.any((t) => t.groupId == null || t.groupId!.isEmpty);
    final filtered = templates
        .where((t) => matchesGroupFilter(t.groupId, _selectedGroup))
        .toList();

    final showSections = _selectedGroup.isEmpty;
    final sections = <MapEntry<String, List<CourseTemplate>>>[];
    if (showSections) {
      for (final g in groups) {
        final items = filtered.where((t) => t.groupId == g.id).toList();
        if (items.isNotEmpty) sections.add(MapEntry(g.name, items));
      }
      final ungrouped = filtered
          .where((t) => t.groupId == null || t.groupId!.isEmpty)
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
        title: '课程模板',
        onBack: () => popOrGo(context, '/calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined, size: 21),
            tooltip: '管理分组',
            onPressed: () => context.push('/templates/groups'),
          ),
          IconButton(
            tooltip: '新增课程模板',
            onPressed: () => context.push('/templates/form'),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            GroupFilterBar(
              groups: groups,
              hasUngrouped: hasUngrouped,
              selected: _selectedGroup,
              onChanged: (g) => setState(() => _selectedGroup = g),
            ),
            if (filtered.isEmpty)
              const EmptyHint('暂无课程模板，点击右上角新增', icon: Icons.menu_book)
            else
              ...sections.map((section) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showSections)
                        GroupSectionHeader(
                            title: section.key,
                            count: section.value.length,
                            unit: '个模板'),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          children: section.value
                              .map((t) =>
                                  _templateRow(t, studentNames, groupNames))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  )),
            const NoteCard(
                '可在新增/编辑模板时选择分组，右上角文件夹图标可管理分组。从右向左滑动列表项并确认删除；编辑模板默认不影响历史排课，可在编辑页勾选「同步更新本月排课」。'),
          ],
        ),
      ),
    );
  }
}
