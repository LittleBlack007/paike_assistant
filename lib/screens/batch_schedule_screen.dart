import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class BatchScheduleScreen extends ConsumerStatefulWidget {
  const BatchScheduleScreen({super.key});

  @override
  ConsumerState<BatchScheduleScreen> createState() =>
      _BatchScheduleScreenState();
}

class _BatchScheduleScreenState extends ConsumerState<BatchScheduleScreen> {
  late DateTime _month;
  int _step = 1;
  bool _initialized = false;
  bool _saving = false;
  final Set<String> _selectedIds = <String>{};
  ConflictPolicy _policy = ConflictPolicy.skip;
  final Map<String, Lesson> _overrides = {};
  final Set<String> _removedIds = {};

  @override
  void initState() {
    super.initState();
    _month = ref.read(selectedMonthProvider);
    final templates =
        ref.read(templatesProvider).value ?? const <CourseTemplate>[];
    if (templates.isNotEmpty) {
      _selectedIds.addAll(templates.map((t) => t.id));
      _initialized = true;
    }
  }

  Future<void> _editLesson(Lesson lesson) async {
    var start = lesson.startTime;
    var end = lesson.endTime;
    await showAppBottomSheet(
      context,
      title: '调整本节时间',
      child: StatefulBuilder(
        builder: (ctx, setStateSheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${lesson.name} · ${lesson.date}',
                style: const TextStyle(fontSize: 13, color: AppColors.sub)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TimeField(
                    label: '开始时间',
                    value: start,
                    onChanged: (v) => setStateSheet(() => start = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TimeField(
                    label: '结束时间',
                    value: end,
                    onChanged: (v) => setStateSheet(() => end = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppButton(
              text: '确定',
              block: true,
              onPressed: () {
                if (DateUtilsX.durationMinutes(start, end) <= 0) {
                  showToast(context, '结束时间需晚于开始时间');
                  return;
                }
                setState(() => _overrides[lesson.id] =
                    lesson.copyWith(startTime: start, endTime: end));
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmGenerate(List<Lesson> preview) async {
    if (_saving) return;
    if (preview.isEmpty) {
      showToast(context, '没有可生成的课程');
      return;
    }
    for (var i = 0; i < preview.length; i++) {
      for (var j = i + 1; j < preview.length; j++) {
        if (ScheduleService.overlaps(preview[i], preview[j])) {
          showToast(context, '预览中存在时间冲突，请调整后再生成');
          return;
        }
      }
    }
    setState(() => _saving = true);
    final int inserted;
    try {
      inserted = await ref.read(repositoryProvider).commitBatch(
            month: DateUtilsX.monthKey(_month),
            generated: preview,
            policy: _policy,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, '生成失败，原课表已保留，请重试');
      return;
    }
    if (!mounted) return;
    ref.read(selectedMonthProvider.notifier).state = _month;
    refreshData(ref);
    final skipped = preview.length - inserted;
    showToast(
        context, '已生成 $inserted 节排课${skipped > 0 ? '，跳过 $skipped 节冲突课程' : ''}');
    popOrGo(context, '/calendar');
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(templatesProvider);
    final lessonsAsync =
        ref.watch(lessonsProvider(DateUtilsX.monthKey(_month)));
    final templates = templatesAsync.valueOrNull ?? const <CourseTemplate>[];
    final lessons = lessonsAsync.valueOrNull ?? const <Lesson>[];
    final failed = templatesAsync.hasError || lessonsAsync.hasError;
    final ready =
        !failed && !templatesAsync.isLoading && !lessonsAsync.isLoading;

    if (!_initialized && templates.isNotEmpty) {
      _selectedIds.addAll(templates.map((t) => t.id));
      _initialized = true;
    }
    final selectedTemplates =
        templates.where((t) => _selectedIds.contains(t.id)).toList();
    final base = _step == 2 && ready
        ? ScheduleService.generateBatchLessons(
            month: _month,
            templates: selectedTemplates,
            existing: lessons,
            conflictPolicy: _policy,
            overrides: _overrides,
            removedIds: _removedIds,
          )
        : const BatchPreview(lessons: [], conflictCount: 0);
    final preview = base.lessons;

    return Scaffold(
      appBar: AppNavBar(
        title: _step == 1 ? '批量排课 · 选模板' : '批量排课 · 预览',
        onBack: () => _step == 1
            ? popOrGo(context, '/calendar')
            : setState(() => _step = 1),
        actions: _step == 1
            ? [
                TextButton(
                  onPressed: _selectedIds.isEmpty
                      ? null
                      : () => setState(() => _step = 2),
                  child: const Text('下一步', style: TextStyle(fontSize: 13)),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: _step == 1
            ? ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                children: [
                  SectionCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Text('起始月份',
                            style:
                                TextStyle(fontSize: 13, color: AppColors.sub)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(AppIcons.back),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _month = DateUtilsX.addMonths(_month, -1);
                            _overrides.clear();
                            _removedIds.clear();
                          }),
                        ),
                        Text(DateUtilsX.monthLabel(_month),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        IconButton(
                          icon: const Icon(AppIcons.forward),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _month = DateUtilsX.addMonths(_month, 1);
                            _overrides.clear();
                            _removedIds.clear();
                          }),
                        ),
                      ],
                    ),
                  ),
                  const FieldLabel('勾选课程模板（多选）'),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: templates.isEmpty
                        ? const EmptyHint('暂无课程模板')
                        : Column(
                            children: templates.map((t) {
                              final checked = _selectedIds.contains(t.id);
                              return InkWell(
                                onTap: () => setState(
                                  () => checked
                                      ? _selectedIds.remove(t.id)
                                      : _selectedIds.add(t.id),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: const BoxDecoration(
                                    color: AppColors.glassSurface,
                                    border: Border(
                                        bottom:
                                            BorderSide(color: AppColors.line)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 9,
                                        height: 9,
                                        margin:
                                            const EdgeInsets.only(right: 10),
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
                                                    fontWeight:
                                                        FontWeight.w600)),
                                            const SizedBox(height: 2),
                                            Text(
                                                '${t.repeatModeLabel}：${t.scheduleText} ${t.startTime}–${t.endTime} · ${t.durationMinutes} 分钟',
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.sub)),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        checked
                                            ? AppIcons.checkCircle
                                            : AppIcons.radio,
                                        color: checked
                                            ? AppColors.primary
                                            : AppColors.grey,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    text: '下一步 · 生成预览',
                    block: true,
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => setState(() => _step = 2),
                  ),
                  const NoteCard('按模板的「星期几重复 / 指定日期 + 时间」生成排课，生成前可逐条调整与删除。'),
                ],
              )
            : ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                children: [
                  SectionCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${DateUtilsX.monthLabel(_month)} 预计生成 ${preview.length} 节课'
                          '${base.conflictCount > 0 ? ' · 发现 ${base.conflictCount} 处冲突' : ''}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        const FieldLabel('与已有课程冲突时'),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                text: '跳过冲突',
                                style: _policy == ConflictPolicy.skip
                                    ? AppButtonStyle.primary
                                    : AppButtonStyle.outline,
                                height: 34,
                                onPressed: () => setState(
                                    () => _policy = ConflictPolicy.skip),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppButton(
                                text: '覆盖冲突',
                                style: _policy == ConflictPolicy.overwrite
                                    ? AppButtonStyle.primary
                                    : AppButtonStyle.outline,
                                height: 34,
                                onPressed: () => setState(
                                    () => _policy = ConflictPolicy.overwrite),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: preview.isEmpty
                        ? EmptyHint(failed
                            ? '无法读取课表，请返回重试'
                            : !ready
                                ? '正在加载课表…'
                                : '没有可生成的课程')
                        : Column(
                            children: preview.map((l) {
                              final d = DateUtilsX.parseDate(l.date);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: const BoxDecoration(
                                  color: AppColors.glassSurface,
                                  border: Border(
                                      bottom:
                                          BorderSide(color: AppColors.line)),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        color: AppColors.fromHex(l.color),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => _editLesson(l),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                '${d.month}/${d.day} 周${DateUtilsX.weekdayLabel(d.weekday)} ${l.name}',
                                                style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight:
                                                        FontWeight.w600)),
                                            const SizedBox(height: 2),
                                            Text(
                                                '${l.startTime}–${l.endTime} · ${l.durationMinutes} 分钟'
                                                '${l.location.isEmpty ? '' : ' · ${l.location}'}',
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.sub)),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 26,
                                      height: 26,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF0F2F7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        icon: const Icon(AppIcons.close,
                                            size: 14, color: AppColors.sub),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => setState(
                                            () => _removedIds.add(l.id)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    text: '确认生成（${preview.length} 节）',
                    block: true,
                    onPressed: preview.isEmpty || _saving
                        ? null
                        : () => _confirmGenerate(preview),
                  ),
                  const NoteCard('点击预览条目可单独调整开始/结束时间，右侧 × 可逐条删除。'),
                ],
              ),
      ),
    );
  }
}
