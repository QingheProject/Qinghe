import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

DateTime _dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// 日期选择结果；[date] 为空表示「无日期」。
class TodoDateSelection {
  const TodoDateSelection(this.date);

  final DateTime? date;
}

/// 滚轮日期选择抽屉，年份覆盖 10 年并支持「无」与快捷日期。
Future<TodoDateSelection?> showTodoDatePicker(
  BuildContext context, {
  required DateTime? initialDate,
  required DateTime today,
}) {
  return showAppSheet<TodoDateSelection>(
    context: context,
    builder: (_) =>
        _TodoDatePickerSheet(initialDate: initialDate, today: today),
  );
}

class _TodoDatePickerSheet extends StatefulWidget {
  const _TodoDatePickerSheet({required this.initialDate, required this.today});

  final DateTime? initialDate;
  final DateTime today;

  @override
  State<_TodoDatePickerSheet> createState() => _TodoDatePickerSheetState();
}

class _TodoDatePickerSheetState extends State<_TodoDatePickerSheet> {
  static const _itemExtent = 44.0;
  static const _yearCount = 10;

  late final DateTime _today;
  late final List<int> _years;
  late final FixedExtentScrollController _yearController;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _dayController;
  late bool _noDate;
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    _today = _dayOnly(widget.today);
    _years = [
      for (
        var year = _today.year - 1;
        year < _today.year - 1 + _yearCount;
        year++
      )
        year,
    ];
    final initial = widget.initialDate == null
        ? _today
        : _dayOnly(widget.initialDate!);
    _noDate = widget.initialDate == null;
    _year = initial.year.clamp(_years.first, _years.last);
    _month = initial.month;
    _day = initial.day.clamp(1, _daysInMonth(_year, _month));
    _yearController = FixedExtentScrollController(
      initialItem: _noDate ? 0 : _year - _years.first + 1,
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

  DateTime? get _selectedDate => _noDate ? null : DateTime(_year, _month, _day);

  void _onYearChanged(int index) {
    if (index == 0) {
      if (_noDate) return;
      setState(() => _noDate = true);
      return;
    }
    final year = _years[index - 1];
    final maxDay = _daysInMonth(year, _month);
    final day = _day > maxDay ? maxDay : _day;
    if (!_noDate && year == _year && day == _day) return;
    setState(() {
      _noDate = false;
      _year = year;
      _day = day;
    });
    if (_dayController.hasClients) _dayController.jumpToItem(day - 1);
  }

  void _onMonthChanged(int index) {
    if (_noDate) return;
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
    if (_noDate) return;
    final day = index + 1;
    if (day == _day) return;
    setState(() => _day = day);
  }

  void _jumpTo(DateTime? date) {
    if (date == null) {
      if (!_noDate) setState(() => _noDate = true);
      return;
    }
    final target = _dayOnly(date);
    final year = target.year.clamp(_years.first, _years.last);
    final month = target.month;
    final day = target.day.clamp(1, _daysInMonth(year, month));
    setState(() {
      _noDate = false;
      _year = year;
      _month = month;
      _day = day;
    });
    _yearController.jumpToItem(year - _years.first + 1);
    _monthController.jumpToItem(month - 1);
    _dayController.jumpToItem(day - 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final days = [
      for (var day = 1; day <= _daysInMonth(_year, _month); day++) day,
    ];
    final nextWeek = _today.add(const Duration(days: 7));
    final quick = <(String, Key, DateTime?)>[
      ('无', const ValueKey('todo-date-quick-none'), null),
      ('今天', const ValueKey('todo-date-quick-today'), _today),
      (
        '明天',
        const ValueKey('todo-date-quick-tomorrow'),
        _today.add(const Duration(days: 1)),
      ),
      ('下周', const ValueKey('todo-date-quick-next-week'), nextWeek),
    ];
    final selected = _selectedDate;

    return AppSheet(
      title: '选择截止日期',
      actions: [
        AppBarActionButton(
          key: const ValueKey('todo-date-confirm'),
          label: '确定',
          onPressed: () =>
              Navigator.of(context).pop(TodoDateSelection(_selectedDate)),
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
                    child: _DateWheel(
                      key: const ValueKey('todo-date-year-wheel'),
                      items: ['无', for (final year in _years) '$year年'],
                      controller: _yearController,
                      onSelected: _onYearChanged,
                      semanticsLabel: '年份',
                    ),
                  ),
                  Expanded(
                    child: IgnorePointer(
                      ignoring: _noDate,
                      child: Opacity(
                        opacity: _noDate ? 0.35 : 1,
                        child: _DateWheel(
                          key: const ValueKey('todo-date-month-wheel'),
                          items: [
                            for (var month = 1; month <= 12; month++) '$month月',
                          ],
                          controller: _monthController,
                          onSelected: _onMonthChanged,
                          semanticsLabel: '月份',
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: IgnorePointer(
                      ignoring: _noDate,
                      child: Opacity(
                        opacity: _noDate ? 0.35 : 1,
                        child: _DateWheel(
                          key: const ValueKey('todo-date-day-wheel'),
                          items: [for (final day in days) '$day日'],
                          controller: _dayController,
                          onSelected: _onDayChanged,
                          semanticsLabel: '日期',
                        ),
                      ),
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
                  selected: selected == entry.$3,
                  onTap: () => _jumpTo(entry.$3),
                ),
              ),
            ],
          ],
        ),
      ],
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
