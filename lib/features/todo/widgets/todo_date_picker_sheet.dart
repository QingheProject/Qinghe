import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

DateTime _dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// 滚轮日期选择抽屉，提供今天 / 明天 / 下周快捷选择。
Future<DateTime?> showTodoDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime today,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AppMotion.style(context),
    builder: (sheetContext) => AppKeyboardInsetPadding(
      child: _TodoDatePickerSheet(initialDate: initialDate, today: today),
    ),
  );
}

class _TodoDatePickerSheet extends StatefulWidget {
  const _TodoDatePickerSheet({required this.initialDate, required this.today});

  final DateTime initialDate;
  final DateTime today;

  @override
  State<_TodoDatePickerSheet> createState() => _TodoDatePickerSheetState();
}

class _TodoDatePickerSheetState extends State<_TodoDatePickerSheet> {
  static const _itemExtent = 44.0;

  late final DateTime _today;
  late final List<int> _years;
  late final FixedExtentScrollController _yearController;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _dayController;
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    _today = _dayOnly(widget.today);
    _years = [
      for (var year = _today.year - 1; year <= _today.year + 2; year++) year,
    ];
    final initial = _dayOnly(widget.initialDate);
    _year = initial.year.clamp(_years.first, _years.last);
    _month = initial.month;
    _day = initial.day.clamp(1, _daysInMonth(_year, _month));
    _yearController = FixedExtentScrollController(
      initialItem: _year - _years.first,
    );
    _monthController = FixedExtentScrollController(initialItem: _month - 1);
    _dayController = FixedExtentScrollController(initialItem: _day - 1);
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  DateTime get _selectedDate => DateTime(_year, _month, _day);

  void _onYearChanged(int index) {
    final year = _years[index];
    final maxDay = _daysInMonth(year, _month);
    final day = _day > maxDay ? maxDay : _day;
    if (year == _year && day == _day) return;
    setState(() {
      _year = year;
      _day = day;
    });
    if (day != _day || _dayController.hasClients) {
      _dayController.jumpToItem(day - 1);
    }
  }

  void _onMonthChanged(int index) {
    final month = index + 1;
    final maxDay = _daysInMonth(_year, month);
    final day = _day > maxDay ? maxDay : _day;
    if (month == _month && day == _day) return;
    setState(() {
      _month = month;
      _day = day;
    });
    if (_dayController.hasClients) _dayController.jumpToItem(day - 1);
  }

  void _onDayChanged(int index) {
    final day = index + 1;
    if (day == _day) return;
    setState(() => _day = day);
  }

  void _jumpTo(DateTime date) {
    final target = _dayOnly(date);
    final year = target.year.clamp(_years.first, _years.last);
    final month = target.month;
    final day = target.day.clamp(1, _daysInMonth(year, month));
    setState(() {
      _year = year;
      _month = month;
      _day = day;
    });
    _yearController.jumpToItem(year - _years.first);
    _monthController.jumpToItem(month - 1);
    _dayController.jumpToItem(day - 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final days = [
      for (var day = 1; day <= _daysInMonth(_year, _month); day++) day,
    ];
    final nextWeek = _today.add(const Duration(days: 7));
    final quick = <(String, Key, DateTime)>[
      ('今天', const ValueKey('todo-date-quick-today'), _today),
      (
        '明天',
        const ValueKey('todo-date-quick-tomorrow'),
        _today.add(const Duration(days: 1)),
      ),
      ('下周', const ValueKey('todo-date-quick-next-week'), nextWeek),
    ];

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.lg,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _SheetCircleButton(
                    key: const ValueKey('todo-date-cancel'),
                    icon: AppIcons.close,
                    tooltip: '取消',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      '选择截止日期',
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _SheetCircleButton(
                    key: const ValueKey('todo-date-confirm'),
                    icon: AppIcons.check,
                    tooltip: '确定日期',
                    primary: true,
                    onTap: () => Navigator.of(context).pop(_selectedDate),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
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
                          child: _DateWheel(
                            key: const ValueKey('todo-date-year-wheel'),
                            items: [for (final year in _years) '$year年'],
                            controller: _yearController,
                            onSelected: _onYearChanged,
                            semanticsLabel: '年份',
                          ),
                        ),
                        Expanded(
                          child: _DateWheel(
                            key: const ValueKey('todo-date-month-wheel'),
                            items: [
                              for (var month = 1; month <= 12; month++)
                                '$month月',
                            ],
                            controller: _monthController,
                            onSelected: _onMonthChanged,
                            semanticsLabel: '月份',
                          ),
                        ),
                        Expanded(
                          child: _DateWheel(
                            key: const ValueKey('todo-date-day-wheel'),
                            items: [for (final day in days) '$day日'],
                            controller: _dayController,
                            onSelected: _onDayChanged,
                            semanticsLabel: '日期',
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
                  for (final (index, entry) in quick.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: _QuickDateButton(
                        key: entry.$2,
                        label: entry.$1,
                        selected: _selectedDate == _dayOnly(entry.$3),
                        onTap: () => _jumpTo(entry.$3),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateWheel extends StatelessWidget {
  const _DateWheel({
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
          itemExtent: _TodoDatePickerSheetState._itemExtent,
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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    items[index],
                    maxLines: 1,
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SheetCircleButton extends StatelessWidget {
  const _SheetCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.primary = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        semanticLabel: tooltip,
        borderRadius: BorderRadius.circular(20),
        color: primary ? colors.accent : colors.surfaceMuted,
        pressedColor: primary
            ? Color.alphaBlend(
                colors.onAccent.withValues(alpha: 0.16),
                colors.accent,
              )
            : context.buttonSurface,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: primary ? colors.onAccent : colors.ink,
          ),
        ),
      ),
    );
  }
}

class _QuickDateButton extends StatelessWidget {
  const _QuickDateButton({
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
