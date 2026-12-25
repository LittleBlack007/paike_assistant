import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim();
    final students = ref.watch(studentsProvider).value ?? const <Student>[];
    final monthKey = DateUtilsX.monthKey(ref.watch(selectedMonthProvider));
    final monthLessons =
        ref.watch(lessonsProvider(monthKey)).value ?? const <Lesson>[];
    final templates = ref.watch(allTemplatesProvider).value ?? const [];
    final templateNames = {for (final t in templates) t.id: t.name};

    final filtered = (query.isEmpty
            ? students
            : students.where((s) => s.name.contains(query)).toList())
        .where((s) => !_removedIds.contains(s.id))
        .toList();

    return Scaffold(
      appBar: AppNavBar(
        title: '学生管理',
        onBack: () => context.go('/calendar'),
        actions: [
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
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: filtered.isEmpty
                  ? const EmptyHint('没有找到学生', icon: Icons.person_search)
                  : Column(
                      children: filtered.map((s) {
                        final attended = monthLessons
                            .where((l) =>
                                !l.isCancelled && l.studentIds.contains(s.id))
                            .toList();
                        final courseName = attended.isEmpty
                            ? '本月暂无排课'
                            : '本月已上 ${attended.length} 节 · ${templateNames[attended.first.templateId] ?? attended.first.name}';
                        return SwipeDeleteRow(
                          key: ValueKey('student-${s.id}'),
                          onDelete: () => _deleteStudent(s),
                          child: InkWell(
                            onTap: () =>
                                context.go('/students/form?id=${s.id}'),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(s.name,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Text(courseName,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.sub)),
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
                      }).toList(),
                    ),
            ),
            const NoteCard(
                '从右向左滑动学生行，右侧会出现垃圾桶图标，点击即可直接删除（无需弹窗）；历史排课与统计记录保留，学生仅标记「已移除」。'),
          ],
        ),
      ),
    );
  }
}
