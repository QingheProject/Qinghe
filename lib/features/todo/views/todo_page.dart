import 'dart:math' as math;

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

String _shortDayLabel(DateTime day, DateTime today) {
  final diff = day.difference(today).inDays;
  if (diff == 0) return '今天';
  if (diff == 1) return '明天';
  if (diff == -1) return '昨天';
  return '${day.month}月${day.day}日';
}

int _comparePending(TodoItem left, TodoItem right) {
  if (left.important != right.important) return left.important ? -1 : 1;
  final byTime = left.time.compareTo(right.time);
  if (byTime != 0) return byTime;
  return left.title.compareTo(right.title);
}

enum _TodoFilter { all, active, completed }

/// 待办页：添加、完成、删除、搜索与筛选待办；数据同步到周 / 日课表。
class TodoPage extends StatefulWidget {
  const TodoPage({this.embedded = false, super.key});

  /// 作为底栏页面时使用页面内标题，不再套一层 AppBar。
  final bool embedded;

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searching = false;
  String _query = '';
  _TodoFilter _filter = _TodoFilter.all;
  bool _pendingExpanded = true;
  bool _completedExpanded = true;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _searchController.clear();
        _query = '';
      }
    });
    if (_searching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  Future<void> _addTodo(LocalTodoRepository repo) async {
    final draft = await showAppSheet<_TodoDraft>(
      context: context,
      builder: (_) => const _TodoEditorSheet(),
    );
    if (draft == null) return;
    await repo.add(
      title: draft.title,
      date: draft.date,
      time: draft.time,
      important: draft.important,
    );
    if (mounted) await showAppToast(context, '待办已添加');
  }

  void _deleteTodo(LocalTodoRepository repo, TodoItem item) {
    repo.remove(item.id);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已删除「${item.title}」'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () => repo.restore(item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<LocalTodoRepository>();
    final searchButton = _RoundIconButton(
      key: const ValueKey('todo-search-button'),
      icon: _searching ? AppIcons.close : AppIcons.search,
      label: _searching ? '关闭搜索' : '搜索待办',
      onTap: _toggleSearch,
    );
    if (widget.embedded) {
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
                titleKey: const ValueKey('todo-page-title'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    searchButton,
                    const SizedBox(width: AppSpace.sm),
                    AppButton(
                      key: const ValueKey('todo-add-button'),
                      label: '添加',
                      icon: AppIcons.add,
                      dense: true,
                      onPressed: () => _addTodo(repo),
                    ),
                  ],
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
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.sm),
          child: searchButton,
        ),
      ],
      footer: AppButton(
        key: const ValueKey('todo-add-button'),
        label: '添加待办',
        icon: AppIcons.add,
        expand: true,
        onPressed: () => _addTodo(repo),
      ),
      children: [_buildBody(context, repo)],
    );
  }

  Widget _buildBody(BuildContext context, LocalTodoRepository repo) {
    final colors = context.colors;
    return Obx(() {
      final items = repo.items;
      final today = _dayOnly(DateTime.now());
      final query = _query.trim().toLowerCase();
      bool matches(TodoItem item) =>
          query.isEmpty || item.title.toLowerCase().contains(query);

      final pending = [
        for (final item in items)
          if (!item.done && matches(item)) item,
      ];
      final completed = [
        for (final item in items)
          if (item.done && matches(item)) item,
      ];
      final pendingGroups = <DateTime, List<TodoItem>>{};
      for (final item in pending) {
        pendingGroups.putIfAbsent(item.day, () => []).add(item);
      }
      for (final list in pendingGroups.values) {
        list.sort(_comparePending);
      }
      final pendingDays = pendingGroups.keys.toList()..sort();
      completed.sort((left, right) {
        final byDay = right.day.compareTo(left.day);
        if (byDay != 0) return byDay;
        return _comparePending(left, right);
      });

      final counts = (
        all: items.length,
        active: items.where((item) => !item.done).length,
        completed: items.where((item) => item.done).length,
      );
      final pendingVisible =
          _filter != _TodoFilter.completed && pending.isNotEmpty;
      final completedVisible =
          _filter != _TodoFilter.active && completed.isNotEmpty;
      final emptyByFilter = _filter == _TodoFilter.active
          ? pending.isEmpty
          : _filter == _TodoFilter.completed
          ? completed.isEmpty
          : pending.isEmpty && completed.isEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: AppMotion.of(context, const Duration(milliseconds: 220)),
            curve: AppMotion.emphasized,
            alignment: Alignment.topCenter,
            child: !_searching
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.md),
                    child: TextField(
                      key: const ValueKey('todo-search-field'),
                      controller: _searchController,
                      focusNode: _searchFocus,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) => setState(() => _query = value),
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: '搜索待办',
                        prefixIcon: Icon(
                          AppIcons.search,
                          size: 20,
                          color: colors.inkMuted,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                key: const ValueKey('todo-search-clear'),
                                tooltip: '清空搜索',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(AppIcons.close, size: 18),
                              ),
                        isDense: true,
                      ),
                    ),
                  ),
          ),
          _TodoOverview(all: items, today: today),
          const SizedBox(height: AppSpace.lg),
          _TodoFilterBar(
            filter: _filter,
            counts: counts,
            onChanged: (filter) => setState(() => _filter = filter),
          ),
          const SizedBox(height: AppSpace.md),
          if (items.isEmpty)
            const AppEmptyState(
              icon: AppIcons.todo,
              title: '还没有待办',
              message: '把要做的事记进来，它会同步出现在对应日期的周课表和日课表里。',
            )
          else if (emptyByFilter)
            _InlineEmpty(
              icon: query.isNotEmpty
                  ? AppIcons.search
                  : _filter == _TodoFilter.completed
                  ? AppIcons.checkCircle
                  : AppIcons.todo,
              title: query.isNotEmpty
                  ? '没有找到相关待办'
                  : _filter == _TodoFilter.completed
                  ? '还没有已完成事项'
                  : '没有待完成的事项',
              message: query.isNotEmpty
                  ? '换个关键词试试，或关闭搜索查看全部待办。'
                  : _filter == _TodoFilter.completed
                  ? '完成一条待办后，它会出现在这里。'
                  : '今天的待办都处理完了，可以休息一下。',
            )
          else ...[
            if (pendingVisible || _filter == _TodoFilter.active) ...[
              _TodoSectionHeader(
                key: const ValueKey('todo-section-pending'),
                label: '进行中',
                count: pending.length,
                expanded: _pendingExpanded,
                onTap: () =>
                    setState(() => _pendingExpanded = !_pendingExpanded),
              ),
              AnimatedSize(
                duration: AppMotion.of(
                  context,
                  const Duration(milliseconds: 220),
                ),
                curve: AppMotion.emphasized,
                alignment: Alignment.topCenter,
                child: _pendingExpanded && pendingVisible
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final day in pendingDays) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 4,
                                top: AppSpace.sm,
                                bottom: AppSpace.sm,
                              ),
                              child: Text(
                                _dayLabel(day, today),
                                key: ValueKey(
                                  'todo-group-'
                                  '${day.year}${day.month}${day.day}',
                                ),
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            for (final item in pendingGroups[day]!) ...[
                              _TodoDismissible(
                                item: item,
                                today: today,
                                onToggle: () => repo.toggle(item.id),
                                onToggleImportant: () =>
                                    repo.toggleImportant(item.id),
                                onDelete: () => _deleteTodo(repo, item),
                              ),
                              const SizedBox(height: AppSpace.sm),
                            ],
                          ],
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
            if (completedVisible || _filter == _TodoFilter.completed) ...[
              const SizedBox(height: AppSpace.sm),
              _TodoSectionHeader(
                key: const ValueKey('todo-section-completed'),
                label: '已完成',
                count: completed.length,
                expanded: _completedExpanded,
                onTap: () =>
                    setState(() => _completedExpanded = !_completedExpanded),
              ),
              AnimatedSize(
                duration: AppMotion.of(
                  context,
                  const Duration(milliseconds: 220),
                ),
                curve: AppMotion.emphasized,
                alignment: Alignment.topCenter,
                child: _completedExpanded && completedVisible
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in completed) ...[
                            _TodoDismissible(
                              item: item,
                              today: today,
                              showDate: true,
                              onToggle: () => repo.toggle(item.id),
                              onToggleImportant: () =>
                                  repo.toggleImportant(item.id),
                              onDelete: () => _deleteTodo(repo, item),
                            ),
                            const SizedBox(height: AppSpace.sm),
                          ],
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        ],
      );
    });
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        color: colors.surfaceMuted,
        pressedColor: context.buttonSurface,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, size: 18, color: colors.ink),
        ),
      ),
    );
  }
}

class _TodoOverview extends StatelessWidget {
  const _TodoOverview({required this.all, required this.today});

  final List<TodoItem> all;
  final DateTime today;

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
    final weekDays = [
      for (var index = 0; index < 7; index++)
        DateTime(monday.year, monday.month, monday.day + index),
    ];
    final maxCount = weekDays
        .map((day) => all.where((item) => item.day == day).length)
        .fold<int>(0, math.max);

    final title = total == 0
        ? '今天还没有待办'
        : pending == 0
        ? '今天的待办全部完成'
        : '今天还有 $pending 件待办';

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: DecoratedBox(
        key: const ValueKey('todo-overview-card'),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: colors.line.withValues(alpha: 0.6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '今天 · ${today.month}月${today.day}日 · '
                          '周${_weekdays[today.weekday - 1]}',
                          style: text.labelSmall?.copyWith(
                            color: colors.inkMuted,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title,
                          key: const ValueKey('todo-overview-title'),
                          style: text.titleLarge?.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          total == 0 ? '把要做的事放进今天的节奏' : '已完成 $done / $total 件',
                          style: text.bodySmall?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 58,
                          height: 58,
                          child: CircularProgressIndicator(
                            value: ratio,
                            strokeWidth: 5,
                            backgroundColor: colors.surface.withValues(
                              alpha: 0.7,
                            ),
                            color: colors.accent,
                          ),
                        ),
                        if (total > 0 && pending == 0)
                          Icon(AppIcons.check, size: 22, color: colors.accent)
                        else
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
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in weekDays)
                    Expanded(
                      child: _WeekRhythmDay(
                        day: day,
                        today: today,
                        count: all.where((item) => item.day == day).length,
                        maxCount: maxCount,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekRhythmDay extends StatelessWidget {
  const _WeekRhythmDay({
    required this.day,
    required this.today,
    required this.count,
    required this.maxCount,
  });

  final DateTime day;
  final DateTime today;
  final int count;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isToday = day == today;
    final ratio = maxCount == 0 ? 0.0 : count / maxCount;
    final barHeight = count == 0 ? 4.0 : 7.0 + 17.0 * ratio;

    return Semantics(
      label:
          '周${_weekdays[day.weekday - 1]}，${day.month}月${day.day}日，'
          '${count == 0 ? '无待办' : '$count 项待办'}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _weekdays[day.weekday - 1],
              style: text.labelSmall?.copyWith(
                color: isToday ? colors.accent : colors.inkFaint,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Container(
              key: ValueKey('todo-week-day-${day.month}-${day.day}'),
              width: 10,
              height: 26,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.fast),
                curve: AppMotion.emphasized,
                width: 10,
                height: barHeight,
                decoration: BoxDecoration(
                  color: isToday
                      ? colors.accent
                      : count > 0
                      ? colors.accent.withValues(alpha: 0.55)
                      : colors.line,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day}',
              style: text.labelSmall?.copyWith(
                color: isToday ? colors.accent : colors.inkFaint,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoFilterBar extends StatelessWidget {
  const _TodoFilterBar({
    required this.filter,
    required this.counts,
    required this.onChanged,
  });

  final _TodoFilter filter;
  final ({int all, int active, int completed}) counts;
  final ValueChanged<_TodoFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        _TodoFilterChip(
          key: const ValueKey('todo-filter-all'),
          label: '全部',
          count: counts.all,
          selected: filter == _TodoFilter.all,
          onTap: () => onChanged(_TodoFilter.all),
        ),
        _TodoFilterChip(
          key: const ValueKey('todo-filter-active'),
          label: '待办',
          count: counts.active,
          selected: filter == _TodoFilter.active,
          onTap: () => onChanged(_TodoFilter.active),
        ),
        _TodoFilterChip(
          key: const ValueKey('todo-filter-completed'),
          label: '已完成',
          count: counts.completed,
          selected: filter == _TodoFilter.completed,
          onTap: () => onChanged(_TodoFilter.completed),
        ),
      ],
    );
  }
}

class _TodoFilterChip extends StatelessWidget {
  const _TodoFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final foreground = selected ? colors.accent : colors.inkMuted;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      color: selected ? colors.accentSoft : colors.surface,
      pressedColor: context.buttonSurface,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: text.labelMedium?.copyWith(
                color: foreground,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? colors.accent.withValues(alpha: 0.14)
                    : colors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                '$count',
                style: text.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoSectionHeader extends StatelessWidget {
  const _TodoSectionHeader({
    required this.label,
    required this.count,
    required this.expanded,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      pressedColor: context.buttonSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            Text(
              label,
              style: text.labelMedium?.copyWith(
                color: colors.inkMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: text.labelSmall?.copyWith(
                color: colors.inkFaint,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            AnimatedRotation(
              turns: expanded ? 0.25 : 0,
              duration: AppMotion.of(context, AppMotion.fast),
              curve: AppMotion.emphasized,
              child: Icon(
                AppIcons.chevronRight,
                size: 16,
                color: colors.inkFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xxl),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, size: 22, color: colors.accent),
          ),
          const SizedBox(height: AppSpace.md),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            message,
            style: text.bodySmall?.copyWith(color: colors.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TodoDismissible extends StatelessWidget {
  const _TodoDismissible({
    required this.item,
    required this.today,
    required this.onToggle,
    required this.onToggleImportant,
    required this.onDelete,
    this.showDate = false,
  });

  final TodoItem item;
  final DateTime today;
  final bool showDate;
  final VoidCallback onToggle;
  final VoidCallback onToggleImportant;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Dismissible(
      key: ValueKey('todo-dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.32},
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.delete,
              size: 18,
              color: Theme.of(context).colorScheme.onError,
            ),
            const SizedBox(width: 6),
            Text(
              '删除',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onError,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: _TodoTile(
        item: item,
        today: today,
        showDate: showDate,
        onToggle: onToggle,
        onToggleImportant: onToggleImportant,
        onDelete: onDelete,
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  const _TodoTile({
    required this.item,
    required this.today,
    required this.onToggle,
    required this.onToggleImportant,
    required this.onDelete,
    required this.showDate,
  });

  final TodoItem item;
  final DateTime today;
  final bool showDate;
  final VoidCallback onToggle;
  final VoidCallback onToggleImportant;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final meta = <Widget>[
      if (showDate)
        _MetaChip(
          icon: AppIcons.calendar,
          label: _shortDayLabel(item.day, today),
          color: colors.inkMuted,
        ),
      if (item.time.isNotEmpty)
        _MetaChip(
          icon: AppIcons.clock,
          label: item.time,
          color: item.done ? colors.inkMuted : colors.accent,
          background: item.done ? colors.surfaceMuted : colors.accentSoft,
        ),
    ];
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: item.important
                ? colors.accent.withValues(alpha: 0.35)
                : colors.line.withValues(alpha: 0.55),
          ),
        ),
        child: Pressable(
          key: ValueKey('todo-tile-${item.id}'),
          onTap: onToggle,
          pressedColor: context.buttonSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TodoCheck(
                  key: ValueKey('todo-toggle-${item.id}'),
                  done: item.done,
                  onTap: onToggle,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.important) ...[
                              Pressable(
                                key: ValueKey(
                                  'todo-important-toggle-${item.id}',
                                ),
                                onTap: onToggleImportant,
                                semanticLabel: '取消重要标记',
                                borderRadius: BorderRadius.circular(
                                  AppRadius.xs,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 1,
                                    right: 6,
                                  ),
                                  child: Icon(
                                    AppIcons.flagFill,
                                    key: ValueKey('todo-important-${item.id}'),
                                    size: 15,
                                    color: colors.accent,
                                  ),
                                ),
                              ),
                            ],
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium?.copyWith(
                                  color: item.done
                                      ? colors.inkFaint
                                      : colors.ink,
                                  fontWeight: item.done
                                      ? FontWeight.w400
                                      : FontWeight.w500,
                                  decoration: item.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: colors.inkFaint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Wrap(spacing: 6, runSpacing: 4, children: meta),
                        ],
                      ],
                    ),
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
    return card;
  }
}

class _TodoCheck extends StatefulWidget {
  const _TodoCheck({required this.done, required this.onTap, super.key});

  final bool done;
  final VoidCallback onTap;

  @override
  State<_TodoCheck> createState() => _TodoCheckState();
}

class _TodoCheckState extends State<_TodoCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: widget.done ? 1 : 0,
  );

  @override
  void didUpdateWidget(_TodoCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.done && !oldWidget.done) {
      if (AppMotion.reduced(context)) {
        _burst.value = 1;
      } else {
        _burst.forward(from: 0);
      }
    } else if (!widget.done && oldWidget.done) {
      _burst.value = 0;
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      checked: widget.done,
      label: widget.done ? '标记为未完成' : '标记为已完成',
      child: Pressable(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 42,
          height: 42,
          child: AnimatedBuilder(
            animation: _burst,
            builder: (context, _) {
              final progress = _burst.value;
              final checkScale = widget.done
                  ? 0.65 + 0.35 * Curves.easeOutCubic.transform(progress)
                  : 0.0;
              return CustomPaint(
                painter: _CheckBurstPainter(
                  progress: progress,
                  color: colors.accent,
                ),
                child: Center(
                  child: AnimatedContainer(
                    duration: AppMotion.of(
                      context,
                      const Duration(milliseconds: 180),
                    ),
                    curve: AppMotion.emphasized,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.done ? colors.accent : Colors.transparent,
                      border: widget.done
                          ? null
                          : Border.all(color: colors.inkMuted, width: 1.8),
                    ),
                    child: widget.done
                        ? Transform.scale(
                            scale: checkScale,
                            child: Icon(
                              AppIcons.check,
                              size: 15,
                              color: colors.onAccent,
                            ),
                          )
                        : null,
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

class _CheckBurstPainter extends CustomPainter {
  const _CheckBurstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final t = Curves.easeOutCubic.transform(progress);
    final alpha = (1 - t).clamp(0.0, 1.0);
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = color.withValues(alpha: alpha * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * (1 - t) + 0.4;
    canvas.drawCircle(center, 13 + 7 * t, ringPaint);
    final dotPaint = Paint()..color = color.withValues(alpha: alpha);
    for (var index = 0; index < 8; index++) {
      final angle = index * math.pi / 4;
      final distance = 14 + 7 * t;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        1.7 * (1 - t) + 0.3,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
    this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? colors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodoDraft {
  const _TodoDraft({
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
      _TodoDraft(
        title: _title.text.trim(),
        date: _date,
        time: _time.text.trim(),
        important: _important,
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
      title: '新建待办',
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
            prefixIcon: Icon(AppIcons.clock, size: 18, color: colors.inkMuted),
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
