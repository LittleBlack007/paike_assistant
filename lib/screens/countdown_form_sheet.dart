import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:paike_assistant/widgets/common.dart';

Future<void> showCountdownFormSheet(
  BuildContext context, {
  CountdownEvent? event,
}) {
  return showAppBottomSheet(
    context,
    title: event == null ? '添加倒计时日程' : '编辑倒计时日程',
    child: _CountdownForm(event: event),
  );
}

class _CountdownForm extends ConsumerStatefulWidget {
  final CountdownEvent? event;

  const _CountdownForm({this.event});

  @override
  ConsumerState<_CountdownForm> createState() => _CountdownFormState();
}

class _CountdownFormState extends ConsumerState<_CountdownForm> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _date;
  late String _time;
  late bool _withTime;
  late String _color;
  late bool _pinToWidget;
  late CountdownRepeatMode _repeatMode;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _title = TextEditingController(text: event?.title ?? '');
    _note = TextEditingController(text: event?.note ?? '');
    _date = event?.date ?? DateTime.now();
    _time = event?.targetTime ?? '';
    _withTime = _time.isNotEmpty;
    _color = event?.color ?? AppColors.hexOf(AppColors.primary);
    _pinToWidget = event?.pinToWidget ?? false;
    _repeatMode = event?.repeatMode ?? CountdownRepeatMode.none;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(context, initialDate: _date);
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showAppTimePicker(context,
        value: _time.isEmpty ? '09:00' : _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    if (title.isEmpty) {
      showToast(context, '请填写日程名称');
      return;
    }
    final dateKey = DateUtilsX.dateKey(_date);
    final time = _withTime ? _time : '';
    final existing = widget.event;
    final event = existing == null
        ? CountdownEvent.create(
            title: title,
            targetDate: dateKey,
            targetTime: time,
            note: _note.text,
            color: _color,
            pinToWidget: _pinToWidget,
            repeatMode: _repeatMode,
          )
        : existing.copyWith(
            title: title,
            targetDate: dateKey,
            targetTime: time,
            note: _note.text,
            color: _color,
            pinToWidget: _pinToWidget,
            repeatMode: _repeatMode,
          );
    setState(() => _saving = true);
    try {
      await ref.read(repositoryProvider).saveCountdown(event);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, '倒计时保存失败，请重试');
      return;
    }
    if (!mounted) return;
    ref.invalidate(countdownsProvider);
    Navigator.pop(context);
    showToast(context, existing == null ? '已添加倒计时' : '已保存修改');
  }

  Future<void> _delete() async {
    final existing = widget.event;
    if (existing == null) return;
    final ok = await showConfirm(
      context,
      title: '删除倒计时',
      message: '确定删除「${existing.title}」吗？',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(repositoryProvider).deleteCountdown(existing.id);
    if (!mounted) return;
    ref.invalidate(countdownsProvider);
    Navigator.pop(context);
    showToast(context, '已删除倒计时');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _fieldLabel('日程名称'),
        const SizedBox(height: 6),
        TextField(
          controller: _title,
          maxLength: 24,
          decoration: const InputDecoration(
            hintText: '例如：期末考、报名截止、演出',
            counterText: '',
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel('目标日期'),
        const SizedBox(height: 6),
        _rowCard(
          child: InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  const Icon(AppIcons.calendar,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_date.year}年${_date.month}月${_date.day}日 '
                      '周${DateUtilsX.weekdayLabel(_date.weekday)}',
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                  const Icon(AppIcons.chevronDown,
                      size: 15, color: AppColors.sub),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _rowCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Icon(AppIcons.clock, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('包含具体时间', style: TextStyle(fontSize: 13.5)),
                ),
                CupertinoSwitch(
                  value: _withTime,
                  onChanged: (value) {
                    setState(() {
                      _withTime = value;
                      if (value && _time.isEmpty) _time = '09:00';
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        if (_withTime) ...[
          const SizedBox(height: 8),
          _rowCard(
            child: InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 28),
                    Expanded(
                      child: Text(_time,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                    const Icon(AppIcons.chevronDown,
                        size: 15, color: AppColors.sub),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _fieldLabel('重复'),
        const SizedBox(height: 6),
        CupertinoSlidingSegmentedControl<CountdownRepeatMode>(
          groupValue: _repeatMode,
          children: const {
            CountdownRepeatMode.none: Padding(
              padding: EdgeInsets.symmetric(vertical: 7),
              child: Text('不重复', style: TextStyle(fontSize: 12.5)),
            ),
            CountdownRepeatMode.lunar: Padding(
              padding: EdgeInsets.symmetric(vertical: 7),
              child: Text('农历重复', style: TextStyle(fontSize: 12.5)),
            ),
            CountdownRepeatMode.solar: Padding(
              padding: EdgeInsets.symmetric(vertical: 7),
              child: Text('新历重复', style: TextStyle(fontSize: 12.5)),
            ),
          },
          onValueChanged: (mode) {
            if (mode != null) setState(() => _repeatMode = mode);
          },
        ),
        const SizedBox(height: 8),
        Text(
          _repeatMode == CountdownRepeatMode.none
              ? '仅倒计时一次'
              : _repeatMode == CountdownRepeatMode.lunar
                  ? '每年按农历同一天重复，如生日、纪念日'
                  : '每年按公历同一天重复，如周年日',
          style: const TextStyle(fontSize: 11, color: AppColors.sub),
        ),
        const SizedBox(height: 16),
        _fieldLabel('标记颜色'),
        const SizedBox(height: 8),
        Row(
          children: AppColors.palette.map((color) {
            final hex = AppColors.hexOf(color);
            final selected = hex == _color;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => setState(() => _color = hex),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(color: AppColors.ink, width: 2)
                        : null,
                  ),
                  child: selected
                      ? const Icon(AppIcons.checkMark,
                          size: 16, color: Colors.white)
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _rowCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('置顶到小组件', style: TextStyle(fontSize: 13.5)),
                      SizedBox(height: 2),
                      Text('置顶后优先展示；未置顶的临近时也会显示',
                          style:
                              TextStyle(fontSize: 10.5, color: AppColors.sub)),
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: _pinToWidget,
                  onChanged: (value) => setState(() => _pinToWidget = value),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel('备注'),
        const SizedBox(height: 6),
        TextField(
          controller: _note,
          maxLines: 2,
          decoration: const InputDecoration(hintText: '可选，补充地点或说明'),
        ),
        const SizedBox(height: 16),
        FormActionBar(
          enabled: !_saving,
          deleteLabel: widget.event != null ? '删除' : null,
          onDelete: _delete,
          saveLabel: _saving ? '保存中…' : '保存',
          onSave: _save,
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) => Text(
        text,
        style: const TextStyle(fontSize: 12, color: AppColors.sub),
      );

  Widget _rowCard({required Widget child}) => Container(
        decoration: BoxDecoration(
          color: const Color(0xB8FFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      );
}
