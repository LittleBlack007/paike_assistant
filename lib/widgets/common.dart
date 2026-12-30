import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';

class AppNavBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget>? actions;

  const AppNavBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.white.withValues(alpha: 0.62),
          leading: onBack == null
              ? const SizedBox.shrink()
              : IconButton(
                  icon: const Icon(AppIcons.back, size: 26),
                  onPressed: onBack,
                ),
          title: Text(title),
          actions: actions ?? const [SizedBox(width: 8)],
        ),
      ),
    );
  }
}

enum AppButtonStyle { primary, outline, ghost, danger }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final bool block;
  final IconData? icon;
  final double height;
  final bool compact;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.block = false,
    this.icon,
    this.height = 40,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = switch (style) {
      AppButtonStyle.primary => Colors.white,
      AppButtonStyle.outline => AppColors.primary,
      AppButtonStyle.ghost => AppColors.ink,
      AppButtonStyle.danger => Colors.white,
    };
    final background = switch (style) {
      AppButtonStyle.primary => AppColors.primary,
      AppButtonStyle.outline => AppColors.glassSurface,
      AppButtonStyle.ghost => const Color(0x80FFFFFF),
      AppButtonStyle.danger => AppColors.red,
    };
    final side = style == AppButtonStyle.outline
        ? const BorderSide(color: AppColors.primary)
        : BorderSide.none;

    final label = Text(
      text,
      style: TextStyle(
          fontSize: compact ? 12 : 13,
          fontWeight: FontWeight.w600,
          color: foreground),
    );
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: foreground,
      backgroundColor: background,
      side: side,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 9 : 12)),
      minimumSize: Size.zero,
      tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
    );
    final button = icon == null
        ? TextButton(
            onPressed: onPressed,
            style: buttonStyle,
            child: label,
          )
        : TextButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: compact ? 14 : 16),
            label: label,
            style: buttonStyle,
          );

    return SizedBox(
      width: block ? double.infinity : null,
      height: compact ? 30 : height,
      child: button,
    );
  }
}

/// iOS 导航栏/弹窗里的纯文字操作按钮：仅语义色文字，无填充与描边，
/// 触控区 ≥ 44×44，避免实心红按钮在顶部栏里显得突兀。
class AppTextAction extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool emphasized;

  const AppTextAction({
    super.key,
    required this.text,
    this.onPressed,
    this.destructive = false,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? AppColors.red
        : (emphasized ? AppColors.primary : AppColors.ink);
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minimumSize: const Size(44, 44),
      onPressed: onPressed,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
          color: color,
        ),
      ),
    );
  }
}

/// 圆角图标破坏性按钮：轻语义红底色 + 垃圾桶图标 + 红色文字，
/// 圆角 12、热区 ≥ 44pt，克制不突兀。
class DestructivePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const DestructivePillButton({
    super.key,
    required this.label,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(AppIcons.delete, size: 16, color: AppColors.red),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.red,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS 风格的表单底部操作栏：删除在左占 1/3、保存在右占 2/3，
/// 顺序与系统导航栏一致；单行紧凑排布。
class FormActionBar extends StatelessWidget {
  final String? deleteLabel;
  final VoidCallback? onDelete;
  final String saveLabel;
  final VoidCallback? onSave;
  final bool enabled;

  const FormActionBar({
    super.key,
    this.deleteLabel,
    this.onDelete,
    required this.saveLabel,
    required this.onSave,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 14, 6),
      decoration: const BoxDecoration(
        color: AppColors.glassSurface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          if (deleteLabel != null && onDelete != null) ...[
            Expanded(
              flex: 1,
              child: DestructivePillButton(
                label: deleteLabel!,
                onPressed: enabled ? onDelete : null,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: AppButton(
              text: saveLabel,
              height: 44,
              block: true,
              onPressed: enabled ? onSave : null,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? leftBorder;
  final Color fill;
  final bool rounded;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.leftBorder,
    this.fill = AppColors.glassSurface,
    this.rounded = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = rounded ? BorderRadius.circular(16) : BorderRadius.zero;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: leftBorder == null
                  ? Border.all(color: AppColors.glassBorder)
                  : Border(
                      left: BorderSide(color: leftBorder!, width: 4),
                      top: const BorderSide(color: AppColors.glassBorder),
                      right: const BorderSide(color: AppColors.glassBorder),
                      bottom: const BorderSide(color: AppColors.glassBorder),
                    ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10000000),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;

  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(fontSize: 12.5, color: AppColors.sub),
          children: required
              ? const [
                  TextSpan(text: ' *', style: TextStyle(color: AppColors.red))
                ]
              : null,
        ),
      ),
    );
  }
}

class AppInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool required;
  final int maxLines;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final TextInputType keyboardType;

  const AppInput({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.required = false,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label, required: required),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            validator: validator,
            onChanged: onChanged,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}

Future<String?> showAppTimePicker(
  BuildContext context, {
  required String value,
  String title = '选择时间',
}) {
  final initial = DateUtilsX.parseTimeOfDay(value);
  var selected = initial;
  return showCupertinoModalPopup<String>(
    context: context,
    builder: (ctx) => _CupertinoPickerSheet(
      title: title,
      onCancel: () => Navigator.pop(ctx),
      onDone: () => Navigator.pop(ctx, DateUtilsX.formatTimeOfDay(selected)),
      child: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.time,
        initialDateTime: DateTime(2000, 1, 1, initial.hour, initial.minute),
        use24hFormat: true,
        onDateTimeChanged: (date) => selected = TimeOfDay.fromDateTime(date),
      ),
    ),
  );
}

class TimeField extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final picked =
        await showAppTimePicker(context, value: value, title: '选择$label');
    if (picked != null && context.mounted) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: true),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(10),
          child: InputDecorator(
            decoration: const InputDecoration(),
            child: Row(
              children: [
                const Icon(AppIcons.clock, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  String title = '选择日期',
}) {
  var selected = DateUtils.dateOnly(initialDate);
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (ctx) => _CupertinoPickerSheet(
      title: title,
      onCancel: () => Navigator.pop(ctx),
      onDone: () => Navigator.pop(ctx, selected),
      child: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.date,
        initialDateTime: selected,
        minimumDate:
            DateTime(initialDate.year < 2000 ? initialDate.year : 2000),
        maximumDate:
            DateTime(initialDate.year > 2100 ? initialDate.year : 2100, 12, 31),
        onDateTimeChanged: (date) => selected = date,
      ),
    ),
  );
}

class DateField extends StatelessWidget {
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final picked =
        await showAppDatePicker(context, initialDate: value, title: '选择$label');
    if (picked != null && context.mounted) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label, required: true),
          InkWell(
            onTap: () => _pick(context),
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: const InputDecoration(),
              child: Row(
                children: [
                  const Icon(AppIcons.event,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    '${value.year}年${value.month}月${value.day}日 周${DateUtilsX.weekdayLabel(value.weekday)}',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CupertinoPickerSheet extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback onCancel;
  final VoidCallback onDone;

  const _CupertinoPickerSheet({
    required this.title,
    required this.child,
    required this.onCancel,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 330,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      color: CupertinoColors.systemBackground.resolveFrom(context),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: Row(
              children: [
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onPressed: onCancel,
                  child: const Text('取消'),
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navTitleTextStyle
                        .copyWith(inherit: false, fontSize: 16),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onPressed: onDone,
                  child: const Text('完成',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class SwipeDeleteRow extends StatefulWidget {
  final Widget child;
  final VoidCallback onDelete;

  const SwipeDeleteRow({
    super.key,
    required this.child,
    required this.onDelete,
  });

  @override
  State<SwipeDeleteRow> createState() => _SwipeDeleteRowState();
}

class _SwipeDeleteRowState extends State<SwipeDeleteRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  void _onDragUpdate(DragUpdateDetails details, double actionWidth) {
    if (actionWidth <= 0) return;
    final delta = -(details.primaryDelta ?? 0) / actionWidth;
    _controller.value = (_controller.value + delta).clamp(0.0, 1.0);
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -300) {
      _animateTo(1);
    } else if (velocity > 300) {
      _animateTo(0);
    } else {
      _animateTo(_controller.value > 0.5 ? 1 : 0);
    }
  }

  Widget _trashAction() {
    return Material(
      color: AppColors.red,
      child: InkWell(
        onTap: widget.onDelete,
        child: const Center(
          child: Icon(AppIcons.delete, color: Colors.white, size: 22),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actionWidth = constraints.maxWidth / 5;
        return Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: actionWidth,
                  height: double.infinity,
                  child: _trashAction(),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final open = _controller.value > 0.01;
                return Transform.translate(
                  offset: Offset(-_controller.value * actionWidth, 0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: open ? () => _animateTo(0) : null,
                    onHorizontalDragStart: (_) => _controller.stop(),
                    onHorizontalDragUpdate: (d) =>
                        _onDragUpdate(d, actionWidth),
                    onHorizontalDragEnd: _onDragEnd,
                    child: IgnorePointer(ignoring: open, child: child),
                  ),
                );
              },
              // Keep the closed row opaque so the delete action does not tint
              // the trailing edge of every list item pink.
              child: Material(color: Colors.white, child: widget.child),
            ),
          ],
        );
      },
    );
  }
}

Future<void> showLessonStudentPicker(
  BuildContext context, {
  required String title,
  required List<Student> students,
  required List<String> selectedIds,
  required ValueChanged<List<String>> onChanged,
}) {
  final selected = selectedIds.toSet();
  return showAppBottomSheet(
    context,
    title: title,
    child: StatefulBuilder(
      builder: (context, setSheetState) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final student in students)
            if (!student.isDeleted || selected.contains(student.id))
              ChipToggle(
                label:
                    student.isDeleted ? '${student.name}(已移除)' : student.name,
                selected: selected.contains(student.id),
                onTap: () {
                  setSheetState(() {
                    if (!selected.remove(student.id)) selected.add(student.id);
                  });
                  onChanged(selected.toList());
                },
              ),
        ],
      ),
    ),
  );
}

class ChipToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedColor;

  const ChipToggle({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final active = selectedColor ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? active : AppColors.glassSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? active : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

const String kUngroupedGroup = '__ungrouped__';

bool matchesGroupFilter(String? groupId, String selectedGroup) {
  if (selectedGroup.isEmpty) return true;
  if (selectedGroup == kUngroupedGroup) {
    return groupId == null || groupId.isEmpty;
  }
  return groupId == selectedGroup;
}

class GroupTag extends StatelessWidget {
  final String label;

  const GroupTag(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 110),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark),
        ),
      ),
    );
  }
}

class GroupFilterBar extends StatelessWidget {
  final List<AppGroup> groups;
  final bool hasUngrouped;
  final String selected;
  final ValueChanged<String>? onChanged;

  const GroupFilterBar({
    super.key,
    required this.groups,
    required this.hasUngrouped,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          ChipToggle(
            label: '全部',
            selected: selected.isEmpty,
            onTap: () => onChanged?.call(''),
          ),
          ...groups.map((g) => ChipToggle(
                label: g.name,
                selected: selected == g.id,
                onTap: () => onChanged?.call(g.id),
              )),
          if (hasUngrouped)
            ChipToggle(
              label: '未分组',
              selected: selected == kUngroupedGroup,
              onTap: () => onChanged?.call(kUngroupedGroup),
            ),
        ],
      ),
    );
  }
}

class GroupSectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final String unit;

  const GroupSectionHeader({
    super.key,
    required this.title,
    required this.count,
    this.unit = '项',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(title,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          const Spacer(),
          Text('$count $unit',
              style: const TextStyle(fontSize: 11.5, color: AppColors.sub)),
        ],
      ),
    );
  }
}

class GroupPicker extends StatelessWidget {
  final String? groupId;
  final List<AppGroup> groups;
  final ValueChanged<String?>? onChanged;

  const GroupPicker({
    super.key,
    required this.groupId,
    required this.groups,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = groupId ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('分组'),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            ChipToggle(
              label: '未分组',
              selected: selected.isEmpty,
              onTap: () => onChanged?.call(null),
            ),
            ...groups.map((g) => ChipToggle(
                  label: g.name,
                  selected: selected == g.id,
                  onTap: () => onChanged?.call(selected == g.id ? null : g.id),
                )),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class NoteCard extends StatelessWidget {
  final String text;
  final Color fill;
  final Color foreground;

  const NoteCard(this.text,
      {super.key,
      this.fill = AppColors.glassSurface,
      this.foreground = AppColors.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6, bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.glassBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Text(text,
                style: TextStyle(fontSize: 12, color: foreground, height: 1.5)),
          ),
        ),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String text;
  final IconData icon;

  const EmptyHint(this.text, {super.key, this.icon = AppIcons.empty});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.grey),
          const SizedBox(height: 10),
          Text(text,
              style: const TextStyle(fontSize: 13, color: AppColors.sub)),
        ],
      ),
    );
  }
}

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void popOrGo(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = '确定',
  bool danger = false,
}) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(message),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('取消'),
        ),
        CupertinoDialogAction(
          isDestructiveAction: danger,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    enableDrag: true,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          color: Colors.white.withValues(alpha: 0.86),
          child: Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.82),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(title,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                        IconButton(
                          icon: const Icon(AppIcons.close, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      child: child,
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
