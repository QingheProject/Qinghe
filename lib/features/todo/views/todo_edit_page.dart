import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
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

/// 新建待办页：顶部关闭与确认，日期 / 重要按钮，以及可展开的高级时间设置。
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
  bool _advanced = false;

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
    final canSave = _valid;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.sm,
                AppSpace.xl,
                AppSpace.sm,
              ),
              child: Row(
                children: [
                  _EditorHeaderButton(
                    key: const ValueKey('todo-close-button'),
                    icon: AppIcons.close,
                    label: '关闭',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      '新建待办事项',
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _EditorHeaderButton(
                    key: const ValueKey('todo-save-button'),
                    icon: AppIcons.check,
                    label: '保存待办',
                    accent: true,
                    onTap: canSave ? _save : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('todo-edit-scroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  AppSpace.md,
                  AppSpace.xl,
                  AppSpace.xl,
                ),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                            icon: _important
                                ? AppIcons.flagFill
                                : AppIcons.flag,
                            label: _important ? '已标记重要' : '标记重要',
                            selected: _important,
                            onTap: () =>
                                setState(() => _important = !_important),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    Pressable(
                      key: const ValueKey('todo-advanced-toggle'),
                      onTap: () => setState(() => _advanced = !_advanced),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      color: colors.surfaceMuted,
                      pressedColor: context.buttonSurface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.md,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              AppIcons.settings,
                              size: 18,
                              color: colors.inkMuted,
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Expanded(
                              child: Text(
                                '高级',
                                style: text.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              _advanced
                                  ? AppIcons.chevronUp
                                  : AppIcons.chevronDown,
                              size: 18,
                              color: colors.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: AppMotion.of(context, AppMotion.medium),
                      curve: AppMotion.emphasized,
                      alignment: Alignment.topCenter,
                      child: _advanced
                          ? Padding(
                              padding: const EdgeInsets.only(top: AppSpace.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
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
                                ],
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Text(
                      '待办会同步显示在对应日期的周课表与日课表。',
                      style: text.bodySmall?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorHeaderButton extends StatelessWidget {
  const _EditorHeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;
    final background = accent
        ? (enabled ? colors.accent : colors.surfaceMuted)
        : colors.surfaceMuted;
    final foreground = accent
        ? (enabled ? colors.onAccent : colors.inkFaint)
        : colors.ink;
    return Tooltip(
      message: label,
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        borderRadius: BorderRadius.circular(20),
        color: background,
        pressedColor: accent
            ? Color.alphaBlend(
                colors.onAccent.withValues(alpha: 0.16),
                colors.accent,
              )
            : context.buttonSurface,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: foreground),
        ),
      ),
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
