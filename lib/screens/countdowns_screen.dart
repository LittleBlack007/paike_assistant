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
    await ref.read(repositoryProvider).deleteCountdown(event.id);
    if (!context.mounted) return;
    refreshData(ref);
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
    for (final event in past) {
      await ref.read(repositoryProvider).deleteCountdown(event.id);
    }
    if (!context.mounted) return;
    refreshData(ref);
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
              for (final event in upcoming)
                _buildCard(context, ref, event, now),
              const SizedBox(height: 12),
            ],
            if (past.isNotEmpty) ...[
              _sectionHeader('已结束', past.length,
                  action: '清理已结束',
                  onAction: () => _clearPast(context, ref, past)),
              for (final event in past) _buildCard(context, ref, event, now),
              const SizedBox(height: 12),
            ],
            const NoteCard('点击日程可编辑；左滑可删除。小组件就近展示最近的倒计时或节假日；开启「置顶到小组件」的日程会优先展示，时间过后或取消置顶即不再显示。'),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(event.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) async {
          await _delete(context, ref, event);
          return true;
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 18),
          decoration: BoxDecoration(
            color: AppColors.red,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(AppIcons.delete, color: Colors.white),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.glassSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => showCountdownFormSheet(context, event: event),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isPast ? AppColors.grey : color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                    const SizedBox(width: 6),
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
                                    fontWeight: FontWeight.w700,
                                    color: isPast
                                        ? AppColors.sub
                                        : AppColors.ink,
                                  ),
                                ),
                              ),
                              if (event.isRepeating)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: event.repeatMode ==
                                              CountdownRepeatMode.lunar
                                          ? const Color(0xFFFFF1E6)
                                          : AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      event.repeatMode.label,
                                      style: TextStyle(
                                          fontSize: 9,
                                          color: event.repeatMode ==
                                                  CountdownRepeatMode.lunar
                                              ? const Color(0xFFE8862A)
                                              : AppColors.primary,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              if (event.pinToWidget && !isPast)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: const Text('置顶',
                                      style: TextStyle(
                                          fontSize: 9,
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(event.dateLabel,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.sub)),
                          if (event.note.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(event.note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10.5, color: AppColors.sub)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
