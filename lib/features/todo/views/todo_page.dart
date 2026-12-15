import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_button.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/models/todo_item.dart';
import 'package:qinghe_app/data/repositories/local_todo_repository.dart';

const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

DateTime _dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _dayLabel(DateTime day, DateTime today) {
  final diff = day.difference(today).inDays;
  if (diff == 0) return '今天';
  if (diff == 1) return '明天';
  if (diff == -1) return '昨天';
  return '${day.month}月${day.day}日 · 周${_weekdays[day.weekday - 1]}';
}

/// 待办页：添加、完成、删除待办；数据同步到周 / 日课表。
class TodoPage extends StatelessWidget {
  const TodoPage({this.embedded = false, super.key});

  /// 作为底栏页面时使用页面内标题，不再套一层 AppBar。
  final bool embedded;

  Future<void> _addTodo(BuildContext context, LocalTodoRepository repo) async {
    final draft = await showAppSheet<_TodoDraft>(
      context: context,
      builder: (_) => const _TodoEditorSheet(),
    );
    if (draft == null) return;
    await repo.add(title: draft.title, date: draft.date, time: draft.time);
    if (context.mounted) await showAppToast(context, '待办已添加');
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<LocalTodoRepository>();
    if (embedded) {
      return SafeArea(
        bottom: false,
        child: AppPageContent(
          child: ListView(
            key: const ValueKey('todo-scroll'),
            padding: AppPageContent.padding.copyWith(
              bottom:
                  MediaQuery.paddingOf(context).bottom +
                  AppSpace.xl +
                  AppSpace.xs,
            ),
            children: [
              AppPageHeader(
                title: '待办',
                trailing: AppButton(
                  key: const ValueKey('todo-add-button'),
                  label: '添加',
                  icon: AppIcons.add,
                  dense: true,
                  onPressed: () => _addTodo(context, repo),
                ),
              ),
              const SizedBox(height: AppSpace.xl),
              _buildBody(context, repo),
            ],
          ),
        ),
      );
    }
    return AppFormPage(
      title: '待办',
      scrollKey: const ValueKey('todo-scroll'),
      footer: AppButton(
        key: const ValueKey('todo-add-button'),
        label: '添加待办',
        icon: AppIcons.add,
        expand: true,
        onPressed: () => _addTodo(context, repo),
      ),
      children: [_buildBody(context, repo)],
    );
  }

  Widget _buildBody(BuildContext context, LocalTodoRepository repo) {
    return Obx(() {
      final items = repo.items;
      final today = _dayOnly(DateTime.now());
      final groups = <DateTime, List<TodoItem>>{};
      for (final item in items) {
        groups.putIfAbsent(item.day, () => []).add(item);
      }
      final days = groups.keys.toList()..sort();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TodoOverview(
            all: items,
            today: today,
            onAdd: () => _addTodo(context, repo),
          ),
          const SizedBox(height: AppSpace.xl),
          if (items.isEmpty)
            AppEmptyState(
              icon: AppIcons.todo,
              title: '还没有待办',
              message: '把要做的事记进来，它会同步出现在对应日期的周课表和日课表里。',
            )
          else
            for (final day in days) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _dayLabel(day, today),
                        key: ValueKey(
                          'todo-group-${day.year}${day.month}${day.day}',
                        ),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    Text(
                      '${groups[day]!.where((item) => !item.done).length} 项待完成',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.colors.inkFaint,
                      ),
                    ),
                  ],
                ),
              ),
              for (final item in groups[day]!) ...[
                _TodoTile(
                  item: item,
                  onToggle: () => repo.toggle(item.id),
                  onDelete: () => repo.remove(item.id),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              const SizedBox(height: AppSpace.sm),
            ],
        ],
      );
    });
  }
}

class _TodoOverview extends StatelessWidget {
  const _TodoOverview({
    required this.all,
    required this.today,
    required this.onAdd,
  });

  final List<TodoItem> all;
  final DateTime today;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final todays = [
      for (final item in all)
        if (item.day == today) item,
    ];
    final done = todays.where((item) => item.done).length;
    final total = todays.length;
    final pending = total - done;
    final ratio = total == 0 ? 0.0 : done / total;
    final monday = today.subtract(Duration(days: today.weekday - 1));

    return AppPanel(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 4,
                        backgroundColor: colors.line,
                        color: colors.accent,
                      ),
                    ),
                    Text(
                      total == 0 ? '—' : '${(ratio * 100).round()}%',
                      style: text.labelSmall?.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '今天 · 周${_weekdays[today.weekday - 1]}',
                      style: text.labelMedium?.copyWith(color: colors.inkMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 0
                          ? '今天还没有待办'
                          : pending == 0
                          ? '今天的待办都完成啦'
                          : '今天还剩 $pending 件待办',
                      key: const ValueKey('todo-overview-title'),
                      style: text.titleMedium?.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Pressable(
                key: const ValueKey('todo-overview-add'),
                onTap: onAdd,
                semanticLabel: '添加待办',
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(AppIcons.add, size: 18, color: colors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            children: [
              for (var index = 0; index < 7; index++)
                Expanded(
                  child: _WeekDayDot(
                    day: DateTime(
                      monday.year,
                      monday.month,
                      monday.day + index,
                    ),
                    today: today,
                    items: all,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekDayDot extends StatelessWidget {
  const _WeekDayDot({
    required this.day,
    required this.today,
    required this.items,
  });

  final DateTime day;
  final DateTime today;
  final List<TodoItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final dayItems = [
      for (final item in items)
        if (item.day == day) item,
    ];
    final has = dayItems.isNotEmpty;
    final allDone = has && dayItems.every((item) => item.done);
    final isToday = day == today;
    final background = isToday
        ? colors.accent
        : has
        ? allDone
              ? colors.surfaceMuted
              : colors.accentSoft
        : colors.surfaceMuted;
    final foreground = isToday
        ? colors.onAccent
        : has && !allDone
        ? colors.accent
        : colors.inkMuted;

    return Semantics(
      label:
          '周${_weekdays[day.weekday - 1]}，${day.month}月${day.day}日，'
          '${has ? '${dayItems.length}项待办' : '无待办'}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            Text(
              _weekdays[day.weekday - 1],
              style: text.labelSmall?.copyWith(
                color: isToday ? colors.accent : colors.inkFaint,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              key: ValueKey('todo-week-day-${day.month}-${day.day}'),
              duration: AppMotion.of(context, AppMotion.fast),
              curve: AppMotion.emphasized,
              width: 30,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                '${day.day}',
                style: text.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: isToday || has
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: has ? 4 : 3,
              height: has ? 4 : 3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: has
                    ? (isToday ? colors.accent : colors.accent)
                    : colors.line,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  const _TodoTile({
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  final TodoItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Pressable(
          key: ValueKey('todo-tile-${item.id}'),
          onTap: onToggle,
          pressedColor: context.buttonSurface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
            child: Row(
              children: [
                Pressable(
                  key: ValueKey('todo-toggle-${item.id}'),
                  onTap: onToggle,
                  semanticLabel: item.done ? '标记为未完成' : '标记为已完成',
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: AnimatedContainer(
                        duration: AppMotion.of(
                          context,
                          const Duration(milliseconds: 180),
                        ),
                        curve: AppMotion.emphasized,
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: item.done ? colors.accent : Colors.transparent,
                          border: item.done
                              ? null
                              : Border.all(color: colors.inkMuted, width: 1.6),
                        ),
                        child: item.done
                            ? Icon(
                                AppIcons.check,
                                size: 14,
                                color: colors.onAccent,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          color: item.done ? colors.inkFaint : colors.ink,
                          fontWeight: item.done
                              ? FontWeight.w400
                              : FontWeight.w500,
                          decoration: item.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: colors.inkFaint,
                        ),
                      ),
                      if (item.time.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.clock,
                              size: 12,
                              color: item.done
                                  ? colors.inkFaint
                                  : colors.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.time,
                              style: text.labelSmall?.copyWith(
                                color: item.done
                                    ? colors.inkFaint
                                    : colors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Pressable(
                  key: ValueKey('todo-delete-${item.id}'),
                  onTap: onDelete,
                  semanticLabel: '删除待办',
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: Icon(
                        AppIcons.delete,
                        size: 16,
                        color: colors.inkFaint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodoDraft {
  const _TodoDraft({
    required this.title,
    required this.date,
    required this.time,
  });

  final String title;
  final DateTime date;
  final String time;
}

class _TodoEditorSheet extends StatefulWidget {
  const _TodoEditorSheet();

  @override
  State<_TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends State<_TodoEditorSheet> {
  final _title = TextEditingController();
  final _time = TextEditingController();
  late final DateTime _today;
  late DateTime _date;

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
      _TodoDraft(
        title: _title.text.trim(),
        date: _date,
        time: _time.text.trim(),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_today.year - 1),
      lastDate: DateTime(_today.year + 2, 12, 31),
      currentDate: _today,
      helpText: '选择待办日期',
      switchToInputEntryModeIcon: const Icon(AppIcons.edit),
      switchToCalendarEntryModeIcon: const Icon(AppIcons.calendar),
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
      title: '添加待办',
      subtitle: '待办会同步显示在对应日期的周课表与日课表。',
      footer: AppButton(
        key: const ValueKey('todo-save-button'),
        label: '保存待办',
        expand: true,
        onPressed: _valid ? _save : null,
      ),
      children: [
        TextField(
          key: const ValueKey('todo-title-field'),
          controller: _title,
          autofocus: true,
          maxLength: 60,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          style: text.bodyMedium,
          decoration: const InputDecoration(hintText: '要做什么？', counterText: ''),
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
        TextField(
          key: const ValueKey('todo-time-field'),
          controller: _time,
          maxLength: 5,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          style: text.bodyMedium,
          decoration: InputDecoration(
            hintText: '时间（可选，如 14:30）',
            counterText: '',
            prefixIcon: Icon(AppIcons.clock, size: 18, color: colors.inkMuted),
          ),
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
