import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/export_service.dart';
import 'package:paike_assistant/services/schedule_service.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _exportData(
      BuildContext context, WidgetRef ref, bool excel) async {
    final monthKey = DateUtilsX.monthKey(ref.read(selectedMonthProvider));
    final stats = ScheduleService.computeStats(
      monthKey,
      ref.read(allLessonsProvider).value ?? const [],
      ref.read(allStudentsProvider).value ?? const <Student>[],
    );
    final path = excel
        ? await ExportService.exportExcel(stats)
        : await ExportService.exportCsv(stats);
    if (!context.mounted) return;
    showToast(context, '已导出：${path.split(Platform.pathSeparator).last}');
    await ExportService.shareFile(path);
  }

  Future<void> _editProfile(
      BuildContext context, WidgetRef ref, String name, String org) async {
    final nameCtrl = TextEditingController(text: name);
    final orgCtrl = TextEditingController(text: org);
    await showAppBottomSheet(
      context,
      title: '编辑个人信息',
      child: Column(
        children: [
          AppInput(label: '老师姓名', controller: nameCtrl, required: true),
          AppInput(label: '机构 / 身份', controller: orgCtrl),
          AppButton(
            text: '保存',
            block: true,
            onPressed: () async {
              await ref.read(settingsProvider.notifier).updateProfile(
                    teacherName: nameCtrl.text,
                    orgName: orgCtrl.text,
                  );
              if (context.mounted) {
                Navigator.pop(context);
                showToast(context, '个人信息已更新');
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final repo = ref.read(repositoryProvider);
    final teacherName = settings.teacherName.trim().isEmpty
        ? '老师'
        : settings.teacherName.trim();
    final orgName = settings.orgName.trim().isEmpty
        ? '点击设置机构 / 身份'
        : settings.orgName.trim();
    final reminderLabel = settings.reminderMinutes == 0
        ? '不提醒'
        : '课前${settings.reminderMinutes}min';

    return Scaffold(
      appBar: const AppNavBar(title: '我的'),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            InkWell(
              onTap: () => _editProfile(context, ref, teacherName, orgName),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.violet],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0x47FFFFFF),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        teacherName.characters.first,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(teacherName,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(orgName,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xE6FFFFFF))),
                        ],
                      ),
                    ),
                    const Icon(AppIcons.edit, size: 18, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: [
                  _cell(context, '倒计时日程',
                      () => context.push('/calendar/countdowns'),
                      leading: AppIcons.clock),
                  _cell(context, '月度统计', () => context.push('/stats'),
                      leading: AppIcons.chart),
                  _cell(context, '导出数据（Excel / CSV）', () {
                    showAppBottomSheet(
                      context,
                      title: '导出数据',
                      child: Column(
                        children: [
                          AppButton(
                            text: '导出当月 Excel（.xlsx）',
                            block: true,
                            onPressed: () {
                              Navigator.pop(context);
                              _exportData(context, ref, true);
                            },
                          ),
                          const SizedBox(height: 10),
                          AppButton(
                            text: '导出当月 CSV',
                            style: AppButtonStyle.outline,
                            block: true,
                            onPressed: () {
                              Navigator.pop(context);
                              _exportData(context, ref, false);
                            },
                          ),
                        ],
                      ),
                    );
                  }, leading: AppIcons.upload),
                  _cell(context, '本地备份与恢复', () {
                    showAppBottomSheet(
                      context,
                      title: '本地备份与恢复',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppButton(
                            text: '导出全部数据备份（JSON）',
                            block: true,
                            onPressed: () async {
                              final path =
                                  await ExportService.exportBackup(repo);
                              if (!context.mounted) return;
                              Navigator.pop(context);
                              showToast(context, '备份已保存');
                              await ExportService.shareFile(path);
                            },
                          ),
                          const SizedBox(height: 10),
                          AppButton(
                            text: '从备份文件恢复',
                            style: AppButtonStyle.outline,
                            block: true,
                            onPressed: () async {
                              final ok = await showConfirm(
                                context,
                                title: '恢复备份',
                                message: '恢复将覆盖本机现有的全部学生、模板与排课数据，确定继续？',
                                confirmText: '恢复',
                                danger: true,
                              );
                              if (!ok || !context.mounted) return;
                              try {
                                final done =
                                    await ExportService.importBackup(repo);
                                if (!context.mounted) return;
                                Navigator.pop(context);
                                if (done) {
                                  refreshData(ref);
                                  showToast(context, '备份已恢复');
                                }
                              } catch (_) {
                                if (!context.mounted) return;
                                Navigator.pop(context);
                                showToast(context, '备份文件无效或恢复失败');
                              }
                            },
                          ),
                          const NoteCard(
                              '纯本地离线版本，建议定期导出 JSON 备份，防止卸载应用导致数据丢失。'),
                        ],
                      ),
                    );
                  }, leading: AppIcons.backup),
                  _cell(
                    context,
                    '云端备份',
                    () => showToast(context, '当前为本地离线版，云同步将在后续版本开放'),
                    leading: AppIcons.cloud,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F9F1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('未开放',
                          style:
                              TextStyle(fontSize: 11, color: AppColors.green)),
                    ),
                  ),
                  _cell(context, '上课提醒', () {
                    showAppBottomSheet(
                      context,
                      title: '上课提醒（占位）',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [15, 30, 0]
                            .map((m) => RadioListTile<int>(
                                  contentPadding: EdgeInsets.zero,
                                  value: m,
                                  groupValue: settings.reminderMinutes,
                                  title: Text(m == 0 ? '不提醒' : '课前 $m 分钟'),
                                  onChanged: (v) async {
                                    if (v == null) return;
                                    await ref
                                        .read(settingsProvider.notifier)
                                        .setReminderMinutes(v);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                ))
                            .toList(),
                      ),
                    );
                  },
                      leading: AppIcons.notification,
                      trailing: Text(reminderLabel,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.primary))),
                  _cell(context, '机构管理（V2）',
                      () => showToast(context, '机构管理员看板将在 V2 版本开放'),
                      leading: AppIcons.business),
                  _cell(context, '关于 / 帮助', () {
                    showAboutDialog(
                      context: context,
                      applicationName: '排课',
                      applicationVersion: '1.0.0',
                      children: [
                        const Text('机构老师月度排课记录工具，支持离线录入、批量排课、复制上月与月度统计导出。'),
                      ],
                    );
                  }, leading: AppIcons.info),
                ],
              ),
            ),
            const NoteCard('数据全部保存在本机 SQLite 数据库中，离线可用，不上传任何个人信息。'),
          ],
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, String title, VoidCallback onTap,
      {IconData? leading, Widget? trailing}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: const BoxDecoration(
          color: AppColors.glassSurface,
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(leading, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: Text(title, style: const TextStyle(fontSize: 14))),
            if (trailing != null) trailing,
            const Icon(AppIcons.forward, size: 18, color: Color(0xFFC2C7D4)),
          ],
        ),
      ),
    );
  }
}
