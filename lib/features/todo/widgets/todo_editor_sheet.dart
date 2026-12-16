import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/features/todo/widgets/todo_date_picker_sheet.dart';

const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

DateTime _dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// 新建待办后带回待办页的草稿。
class TodoDraft {
  const TodoDraft({
    required this.title,
    required this.date,
    required this.time,
    required this.important,
  });

  final String title;
  final DateTime date;
  final String time;
  final bool important;
}

/// 新建待办抽屉：填写标题、日期、时间与重要标记。
class TodoEditorSheet extends StatefulWidget {
  const TodoEditorSheet({super.key});

  @override
  State<TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends State<TodoEditorSheet> {
  final _title = TextEditingController();
  final _time = TextEditingController();
  late final DateTime _today;
  late DateTime _date;
  bool _important = false;

  @override
  void initState() {
    super.initState();
    _today = _dayOnly(DateTime.now());
    _date = _today;
  }

  @override
  void dispose() {
    _title.dispose();
    _time.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty;

  void _save() {
    if (!_valid) return;
    Navigator.of(context).pop(
      TodoDraft(
        title: _title.text.trim(),
        date: _date,
        time: _time.text.trim(),
        important: _important,
      ),
    );
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showTodoDatePicker(
      context,
      initialDate: _date,
      today: _today,
    );
    if (picked == null || !mounted) return;
    setState(() => _date = _dayOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final quick = <(String, DateTime)>[
      ('今天', _today),
      ('明天', _today.add(const Duration(days: 1))),
      ('后天', _today.add(const Duration(days: 2))),
    ];
    final isQuick = quick.any((entry) => entry.$2 == _date);

    return AppSheet(
      title: '新建待办',
      subtitle: '待办会同步显示在对应日期的周课表与日课表。',
      actions: [
        AppBarActionButton(
          key: const ValueKey('todo-save-button'),
          label: '保存',
          onPressed: _valid ? _save : null,
        ),
      ],
      children: [
        Column(
          key: const ValueKey('todo-edit-scroll'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('todo-title-field'),
              controller: _title,
              autofocus: true,
              maxLength: 60,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              style: text.titleMedium,
              decoration: const InputDecoration(
                hintText: '准备做什么？',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text('日期', style: text.labelMedium),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final entry in quick)
                  _DateChip(
                    key: ValueKey(
                      entry.$1 == '今天'
                          ? 'todo-date-today'
                          : entry.$1 == '明天'
                          ? 'todo-date-tomorrow'
                          : 'todo-date-after',
                    ),
                    label: entry.$1,
                    selected: _date == entry.$2,
                    onTap: () => setState(() => _date = entry.$2),
                  ),
                _DateChip(
                  key: const ValueKey('todo-date-pick'),
                  label: isQuick
                      ? '选择日期'
                      : '${_date.month}月${_date.day}日 · 周'
                            '${_weekdays[_date.weekday - 1]}',
                  selected: !isQuick,
                  onTap: _pickDate,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),
            Text('时间（可选）', style: text.labelMedium),
            const SizedBox(height: AppSpace.sm),
            TextField(
              key: const ValueKey('todo-time-field'),
              controller: _time,
              maxLength: 5,
              keyboardType: TextInputType.datetime,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              style: text.bodyMedium,
              decoration: InputDecoration(
                hintText: '如 14:30',
                counterText: '',
                prefixIcon: Icon(
                  AppIcons.clock,
                  size: 18,
                  color: colors.inkMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Pressable(
              key: const ValueKey('todo-important-toggle'),
              onTap: () => setState(() => _important = !_important),
              borderRadius: BorderRadius.circular(AppRadius.md),
              color: _important ? colors.accentSoft : colors.surfaceMuted,
              pressedColor: context.buttonSurface,
              selected: _important,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      _important ? AppIcons.flagFill : AppIcons.flag,
                      size: 17,
                      color: _important ? colors.accent : colors.inkMuted,
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Text(
                        '标记为重要',
                        style: text.labelMedium?.copyWith(
                          color: _important ? colors.accent : colors.inkMuted,
                          fontWeight: _important
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.fast),
                      child: _important
                          ? Icon(
                              AppIcons.checkCircle,
                              key: const ValueKey(true),
                              size: 18,
                              color: colors.accent,
                            )
                          : Icon(
                              AppIcons.checkCircle,
                              key: const ValueKey(false),
                              size: 18,
                              color: colors.line,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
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
      borderRadius: BorderRadius.circular(AppRadius.sm),
      color: selected ? colors.accentSoft : colors.surfaceMuted,
      pressedColor: context.buttonSurface,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Text(
          label,
          style: text.labelMedium?.copyWith(
            color: selected ? colors.accent : colors.inkMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
