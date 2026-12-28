import 'package:flutter/material.dart';
import 'package:paike_assistant/models/app_group.dart';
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
    return AppBar(
      automaticallyImplyLeading: false,
      leading: onBack == null
          ? const SizedBox.shrink()
          : IconButton(
              icon: const Icon(Icons.chevron_left, size: 26),
              onPressed: onBack,
            ),
      title: Text(title),
      actions: actions ?? const [SizedBox(width: 8)],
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

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.block = false,
    this.icon,
    this.height = 40,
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
      AppButtonStyle.outline => Colors.white,
      AppButtonStyle.ghost => const Color(0xFFEEF0F6),
      AppButtonStyle.danger => AppColors.red,
    };
    final side = style == AppButtonStyle.outline
        ? const BorderSide(color: AppColors.primary)
        : BorderSide.none;

    return SizedBox(
      width: block ? double.infinity : null,
      height: height,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.check, size: 16),
        label: Text(
          text,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: foreground),
        ),
        style: TextButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: background,
          side: side,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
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
    this.fill = Colors.white,
    this.rounded = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: rounded ? BorderRadius.circular(12) : BorderRadius.zero,
        border: leftBorder == null
            ? null
            : Border(left: BorderSide(color: leftBorder!, width: 4)),
      ),
      child: child,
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
    final picked = await showTimePicker(
      context: context,
      initialTime: DateUtilsX.parseTimeOfDay(value),
      helpText: '选择$label',
    );
    if (picked != null && context.mounted) {
      onChanged(DateUtilsX.formatTimeOfDay(picked));
    }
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
                const Icon(Icons.schedule, size: 16, color: AppColors.primary),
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
    final picked = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '选择$label',
    );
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
                  const Icon(Icons.event, size: 16, color: AppColors.primary),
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
          child: Icon(Icons.delete_outline, color: Colors.white, size: 22),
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
              child: Material(color: Colors.white, child: widget.child),
            ),
          ],
        );
      },
    );
  }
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
          color: selected ? active : Colors.white,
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
              fontSize: 10.5, fontWeight: FontWeight.w600,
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
                  fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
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
                  onTap: () =>
                      onChanged?.call(selected == g.id ? null : g.id),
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
      {super.key, this.fill = Colors.white, this.foreground = AppColors.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6, bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 12, color: foreground, height: 1.5)),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String text;
  final IconData icon;

  const EmptyHint(this.text, {super.key, this.icon = Icons.event_busy});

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

Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = '确定',
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: Text(message,
          style: const TextStyle(
              fontSize: 13.5, color: AppColors.sub, height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('取消', style: TextStyle(color: AppColors.sub)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmText,
            style: TextStyle(
              color: danger ? AppColors.red : AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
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
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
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
                    icon: const Icon(Icons.close, size: 20),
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
  );
}
