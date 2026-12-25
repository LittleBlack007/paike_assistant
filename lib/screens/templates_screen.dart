import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

  Future<void> _deleteTemplate(CourseTemplate t) async {
    setState(() => _removedIds.add(t.id));
    await ref.read(repositoryProvider).softDeleteTemplate(t.id);
    if (!mounted) return;
    refreshData(ref);
    showToast(context, '模板已删除');
  }

  @override
  Widget build(BuildContext context) {
    final templates =
        (ref.watch(templatesProvider).value ?? const <CourseTemplate>[])
            .where((t) => !_removedIds.contains(t.id))
            .toList();
    final studentsAsync = ref.watch(allStudentsProvider);
    final studentNames = <String, String>{
      for (final s in studentsAsync.value ?? const <Student>[]) s.id: s.name
    };

    return Scaffold(
      appBar: AppNavBar(
        title: '课程模板',
        onBack: () => context.go('/calendar'),
        actions: [
          TextButton(
            onPressed: () => context.go('/templates/form'),
            child: const Text('＋新增', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: templates.isEmpty
                  ? const EmptyHint('暂无课程模板，点击右上角新增', icon: Icons.menu_book)
                  : Column(
                      children: templates.map((t) {
                        final defaultStudents = t.defaultStudentIds
                            .map((id) => studentNames[id] ?? '已移除学生')
                            .join('、');
                        return SwipeDeleteRow(
                          key: ValueKey('template-${t.id}'),
                          onDelete: () => _deleteTemplate(t),
                          child: InkWell(
                            onTap: () =>
                                context.go('/templates/form?id=${t.id}'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                    bottom: BorderSide(color: AppColors.line)),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t.name,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${t.weekdaysText} · ${t.startTime}–${t.endTime}'
                                          ' · ${t.durationMinutes}min · 默认${t.defaultStudentIds.length}人',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.sub),
                                        ),
                                        if (defaultStudents.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 2),
                                            child: Text(
                                              '学生：$defaultStudents',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.primaryDark),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Text('编辑 ›',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.primary)),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const NoteCard(
                '从右向左滑动列表项，右侧会出现垃圾桶图标，点击即可直接删除（无需弹窗）；编辑模板默认不影响历史排课，可在编辑页勾选「同步更新本月排课」。'),
          ],
        ),
      ),
    );
  }
}
