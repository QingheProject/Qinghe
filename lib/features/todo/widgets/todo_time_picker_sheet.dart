import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 时间选择结果；[time] 为空表示不设置时间。
class TodoTimeSelection {
  const TodoTimeSelection(this.time);

  final String time;
}

Future<TodoTimeSelection?> showTodoTimePicker(
  BuildContext context, {
  String initialTime = '',
}) {
  return showAppSheet<TodoTimeSelection>(
    context: context,
    builder: (_) => _TodoTimePickerSheet(initialTime: initialTime),
  );
}

class _TodoTimePickerSheet extends StatefulWidget {
  const _TodoTimePickerSheet({required this.initialTime});

  final String initialTime;

  @override
  State<_TodoTimePickerSheet> createState() => _TodoTimePickerSheetState();
}

class _TodoTimePickerSheetState extends State<_TodoTimePickerSheet> {
  static const _itemExtent = 44.0;

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final int _initialHour;
  late final int _initialMinute;
  late int _hour;
  late int _minute;
  late bool _noTime;

  @override
  void initState() {
    super.initState();
    final parts = widget.initialTime.split(':');
    final now = DateTime.now();
    final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
    _noTime = widget.initialTime.trim().isEmpty;
    _hour = hour != null && hour >= 0 && hour <= 23 ? hour : now.hour;
    _minute = minute != null && minute >= 0 && minute <= 59
        ? minute
        : _noTime
        ? now.minute
        : 0;
    _initialHour = _hour;
    _initialMinute = _minute;
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  String get _selectedTime =>
      '${_hour.toString().padLeft(2, '0')}:'
      '${_minute.toString().padLeft(2, '0')}';

  void _onHourChanged(int index) {
    if (_noTime && index == _initialHour) return;
    setState(() {
      _hour = index;
      _noTime = false;
    });
  }

  void _onMinuteChanged(int index) {
    if (_noTime && index == _initialMinute) return;
    setState(() {
      _minute = index;
      _noTime = false;
    });
  }

  void _jumpTo(int hour, int minute) {
    setState(() {
      _hour = hour;
      _minute = minute;
      _noTime = false;
    });
    _hourController.jumpToItem(hour);
    _minuteController.jumpToItem(minute);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    return AppSheet(
      title: '选择时间',
      actions: [
        AppBarActionButton(
          key: const ValueKey('todo-time-confirm'),
          label: '确定',
          onPressed: () => Navigator.of(
            context,
          ).pop(TodoTimeSelection(_noTime ? '' : _selectedTime)),
        ),
      ],
      children: [
        SizedBox(
          height: _itemExtent * 4,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: _itemExtent,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _TimeWheel(
                      key: const ValueKey('todo-time-hour-wheel'),
                      items: [
                        for (var hour = 0; hour < 24; hour++)
                          hour.toString().padLeft(2, '0'),
                      ],
                      controller: _hourController,
                      onSelected: _onHourChanged,
                      semanticsLabel: '小时',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.xs,
                    ),
                    child: Text(
                      ':',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _TimeWheel(
                      key: const ValueKey('todo-time-minute-wheel'),
                      items: [
                        for (var minute = 0; minute < 60; minute++)
                          minute.toString().padLeft(2, '0'),
                      ],
                      controller: _minuteController,
                      onSelected: _onMinuteChanged,
                      semanticsLabel: '分钟',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: _TimeQuickButton(
                key: const ValueKey('todo-time-quick-none'),
                label: '无',
                selected: _noTime,
                onTap: () => setState(() => _noTime = true),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _TimeQuickButton(
                key: const ValueKey('todo-time-quick-now'),
                label: '现在',
                selected:
                    !_noTime && _hour == now.hour && _minute == now.minute,
                onTap: () => _jumpTo(now.hour, now.minute),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimeWheel extends StatelessWidget {
  const _TimeWheel({
    required this.items,
    required this.controller,
    required this.onSelected,
    required this.semanticsLabel,
    super.key,
  });

  final List<String> items;
  final FixedExtentScrollController controller;
  final ValueChanged<int> onSelected;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: _TodoTimePickerSheetState._itemExtent,
          physics: const FixedExtentScrollPhysics(),
          overAndUnderCenterOpacity: 0.35,
          useMagnifier: true,
          magnification: 1.04,
          onSelectedItemChanged: onSelected,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: items.length,
            builder: (context, index) {
              if (index < 0 || index >= items.length) return null;
              return Center(
                child: Text(
                  items[index],
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimeQuickButton extends StatelessWidget {
  const _TimeQuickButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      selected: selected,
      borderRadius: BorderRadius.circular(AppRadius.md),
      color: selected ? colors.accentSoft : colors.surfaceMuted,
      pressedColor: context.buttonSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Center(
          child: Text(
            label,
            style: text.labelMedium?.copyWith(
              color: selected ? colors.accent : colors.inkMuted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
