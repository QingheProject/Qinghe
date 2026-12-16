import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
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

/// 新建待办页：标准顶栏，日期与重要按钮放在输入框下方。
class TodoEditPage extends StatefulWidget {
  const TodoEditPage({super.key});

  @override
  State<TodoEditPage> createState() => _TodoEditPageState();
}

class _TodoEditPageState extends State<TodoEditPage> {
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

  String get _dateLabel {
    final diff = _date.difference(_today).inDays;
    if (diff == 0) return '今天';
    if (diff == 1) return '明天';
    return '${_date.month}月${_date.day}日 · 周'
        '${_weekdays[_date.weekday - 1]}';
  }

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

    return AppFormPage(
      title: '新建待办',
      scrollKey: const ValueKey('todo-edit-scroll'),
      actions: [
        AppBarActionButton(
          key: const ValueKey('todo-save-button'),
          label: '保存',
          onPressed: _valid ? _save : null,
        ),
      ],
      children: [
        Text('要做什么', style: text.labelMedium),
        const SizedBox(height: AppSpace.sm),
        TextField(
          key: const ValueKey('todo-title-field'),
          controller: _title,
          autofocus: true,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
          style: text.titleMedium,
          decoration: const InputDecoration(
            hintText: '准备做什么？',
            counterText: '',
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Row(
          children: [
            Expanded(
              child: _EditorOptionButton(
                key: const ValueKey('todo-date-button'),
                icon: AppIcons.calendar,
                label: _dateLabel,
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _EditorOptionButton(
                key: const ValueKey('todo-important-toggle'),
                icon: _important ? AppIcons.flagFill : AppIcons.flag,
                label: _important ? '已标记重要' : '标记重要',
                selected: _important,
                onTap: () => setState(() => _important = !_important),
              ),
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
            prefixIcon: Icon(AppIcons.clock, size: 18, color: colors.inkMuted),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
          '待办会同步显示在对应日期的周课表与日课表。',
          style: text.bodySmall?.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}

class _EditorOptionButton extends StatelessWidget {
  const _EditorOptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final color = selected ? colors.accent : colors.inkMuted;
    return Pressable(
      onTap: onTap,
      selected: selected,
      borderRadius: BorderRadius.circular(AppRadius.md),
      color: selected ? colors.accentSoft : colors.surfaceMuted,
      pressedColor: context.buttonSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
