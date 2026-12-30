import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/screens/countdown_form_sheet.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/widgets/common.dart';

class CountdownsScreen extends ConsumerWidget {
  const CountdownsScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref,
      CountdownEvent event) async {
    final ok = await showConfirm(
      context,
      title: '删除倒计时',
      message: '确定删除「${event.title}」吗？',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await ref.read(repositoryProvider).deleteCountdown(event.id);
    if (!context.mounted) return;
    ref.invalidate(countdownsProvider);
    showToast(context, '已删除倒计时');
  }

  Future<void> _clearPast(
      BuildContext context, WidgetRef ref, List<CountdownEvent> past) async {
    final ok = await showConfirm(
      context,
      title: '清理已结束',
      message: '确定删除 ${past.length} 条已结束的倒计时吗？',
      confirmText: '清理',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final repo = ref.read(repositoryProvider);
    for (final event in past) {
      await repo.deleteCountdown(event.id);
    }
    if (!context.mounted) return;
    ref.invalidate(countdownsProvider);
    showToast(context, '已清理 ${past.length} 条倒计时');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(countdownsProvider);
    final now = DateTime.now();
    final upcoming = <CountdownEvent>[];
    final past = <CountdownEvent>[];
    for (final event in eventsAsync.value ?? const <CountdownEvent>[]) {
      if (event.daysUntil(now) >= 0) {
        upcoming.add(event);
      } else {
        past.add(event);
      }
    }
    upcoming.sort((a, b) => a.nextDate(now).compareTo(b.nextDate(now)));
    past.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppNavBar(
        title: '倒计时日程',
        onBack: () => popOrGo(context, '/calendar'),
        actions: [
          IconButton(
            tooltip: '添加倒计时',
            onPressed: () => showCountdownFormSheet(context),
            icon: const Icon(AppIcons.addCircle),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            if (eventsAsync.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (upcoming.isEmpty && past.isEmpty)
              const EmptyHint('还没有倒计时日程，点击右上角「＋」添加'),
            if (upcoming.isNotEmpty) ...[
              _sectionHeader('进行中', upcoming.length),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    for (final event in upcoming)
                      _buildCard(context, ref, event, now),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (past.isNotEmpty) ...[
              _sectionHeader('已结束', past.length,
                  action: '清理已结束',
                  onAction: () => _clearPast(context, ref, past)),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    for (final event in past) _buildCard(context, ref, event, now),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            const NoteCard('点击日程可编辑；左滑露出删除按钮，点击删除需二次确认。小组件就近展示最近的倒计时或节假日；开启「置顶到小组件」的日程会优先展示，时间过后或取消置顶即不再显示。'),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, int count,
      {String? action, VoidCallback? onAction}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
      child: Row(
        children: [
          Text('$title ($count)',
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const Spacer(),
          if (action != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
              child: Text(action,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.sub)),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(
      BuildContext context, WidgetRef ref, CountdownEvent event, DateTime now) {
    final days = event.daysUntil(now);
    final isPast = days < 0;
    final color = event.colorValue;

    return SwipeDeleteRow(
      key: ValueKey('countdown-${event.id}'),
      onDelete: () => _delete(context, ref, event),
      child: InkWell(
        onTap: () => showCountdownFormSheet(context, event: event),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.glassSurface,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 74,
                child: Text(
                  event.countdownText(now),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: days == 0 ? 19 : (isPast ? 13 : 28),
                    fontWeight: FontWeight.w700,
                    color: isPast ? AppColors.sub : color,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isPast ? AppColors.sub : AppColors.ink,
                            ),
                          ),
                        ),
                        if (event.isRepeating) ...[
                          const SizedBox(width: 6),
                          _pill(
                            event.repeatMode.label,
                            background: event.repeatMode ==
                                    CountdownRepeatMode.lunar
                                ? const Color(0xFFFFF1E6)
                                : AppColors.primaryLight,
                            foreground: event.repeatMode ==
                                    CountdownRepeatMode.lunar
                                ? const Color(0xFFE8862A)
                                : AppColors.primary,
                          ),
                        ],
                        if (event.pinToWidget && !isPast) ...[
                          const SizedBox(width: 4),
                          _pill('置顶',
                              background: AppColors.primaryLight,
                              foreground: AppColors.primary),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(event.dateLabel,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.sub)),
                    if (event.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(event.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.sub)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text,
      {required Color background, required Color foreground}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 9, color: foreground, fontWeight: FontWeight.w600)),
    );
  }
}
