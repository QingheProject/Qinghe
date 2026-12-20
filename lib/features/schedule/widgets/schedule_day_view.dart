import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/strike_text.dart';
import 'package:qinghe_app/data/models/lesson_occurrence.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';
import 'package:qinghe_app/data/models/todo_item.dart';
import 'package:qinghe_app/data/repositories/local_todo_repository.dart';
import 'package:qinghe_app/features/home/widgets/lesson_sheet.dart';
import 'package:qinghe_app/features/schedule/controllers/schedule_controller.dart';
import 'package:qinghe_app/features/schedule/widgets/exam_sheet.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';

const _weekdayLabels = ['一', '二', '三', '四', '五', '六', '日'];

/// 时间线里每一格（一节课或一场考试）的固定高度。
const _entryHeight = 84.0;

/// 一天的小标题高度，也用于计算滚出列表时的淡出距离。
const _headerHeight = 34.0;

/// 两天之间的间距。
const _dayGap = 6.0;

/// 列表顶部内边距。滚动位置换算页码时要先减掉它。
const _listTopPadding = AppSpace.xs;
const _listBottomGap = 24.0;

/// 没课的日子在标题下方留给说明文字的高度。
const _emptyHeight = 20.0;

/// 一天有待办时，标题下方待办条的固定高度。
const _todoStripHeight = 34.0;

/// 时间轴轨道所在列：左侧时间（[railTimeWidth]）之后、卡片之前。
const _railTimeWidth = 54.0;
const _railGap = 10.0;
const _railTrackWidth = 16.0;

/// 轨道中心相对区块左边的距离。有课的日子和时间线都按这个值对齐，
/// 保证空档的虚线与每一段的实线共线。
const _railCenter = _railTimeWidth + _railGap + _railTrackWidth / 2;

/// 日视图：一条覆盖整学期的竖向时间线。
///
/// - 每天一个小标题，有课的日子每节课一个站点，站点之间是实线；
///   没课的日子、周末以及两天的空隙都画虚线，且与有课日的轨道严格共线。
/// - 小标题随列表滚动，在越过列表顶边时逐渐淡出，滚回时逐渐恢复。
class ScheduleDayView extends StatefulWidget {
  const ScheduleDayView({
    required this.controller,
    required this.colorScheme,
    required this.saturation,
    super.key,
  });

  final ScheduleController controller;
  final CourseColorScheme colorScheme;
  final double saturation;

  @override
  State<ScheduleDayView> createState() => _ScheduleDayViewState();
}

enum _DayEdge { top, bottom }

class _ScheduleDayViewState extends State<ScheduleDayView> {
  static const _minEdgePull = 24.0;
  final ScrollController _list = ScrollController();
  _DayEdge? _lastPull;
  double _pullDistance = 0;
  final _edgeHint = ValueNotifier<(_DayEdge, String)?>(null);
  Worker? _todoWorker;
  Worker? _dateWorker;

  late List<double> _heights;
  late List<double> _offsets;

  /// 上一次计算布局时的课表与天数；不变就不重算。
  Object? _layoutKey;
  late int _activePage;
  late int _leadingPage;

  /// 随滚动更新当前小标题的透明度，不重建整条时间线。
  final ValueNotifier<double> _titleOpacity = ValueNotifier<double>(1);

  /// 选择日期、回到今天等程序化滚动期间忽略滚动回调。
  bool _syncing = false;

  /// 首帧内容还没测量出滚动范围时，跳转会被夹到 0；用有限的几帧重试。
  static const _maxRetries = 6;
  int _jumpRetries = 0;

  ScheduleController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _activePage = _controller.displayedDatePage;
    _leadingPage = _activePage;
    _ensureLayout();
    _list.addListener(_onScroll);
    if (Get.isRegistered<LocalTodoRepository>()) {
      _todoWorker = ever(Get.find<LocalTodoRepository>().reactiveItems, (_) {
        if (!mounted) return;
        _layoutKey = null;
        _ensureLayout();
        setState(() {});
      });
    }
    // 顶栏单独订阅后，日视图不会再随父级重建；这里自己监听选中日期，
    // 日历抽屉选了别的天 / 「回到今天」时仍能滚过去。
    _dateWorker = ever<DateTime?>(_controller.selectedDate, (date) {
      if (date == null || !mounted || _syncing) return;
      final target = _controller.displayedDatePage;
      if (target == _activePage) return;
      _activePage = target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpToPage(target);
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jumpToPage(_activePage, animate: false);
    });
  }

  @override
  void didUpdateWidget(ScheduleDayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = _heights;
    final hadLayout = _layoutKey != null;
    _ensureLayout();
    final layoutChanged =
        hadLayout &&
        (previous.length != _heights.length ||
            !_sameHeights(previous, _heights));
    final target = _controller.displayedDatePage;
    if (target != _activePage && !_syncing) {
      _activePage = target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jumpToPage(target);
      });
    } else if (layoutChanged && !_syncing) {
      // 课表刚加载完（或导入更新）时每天的高度会变，按控制器里的选中日期
      // 重新对齐滚动位置；不能用旧的页码，否则会落到别的日子。
      final page = _controller.displayedDatePage;
      _activePage = page;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jumpToPage(page, animate: false);
      });
    }
  }

  static bool _sameHeights(List<double> left, List<double> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if ((left[index] - right[index]).abs() > 0.01) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _list.removeListener(_onScroll);
    _todoWorker?.dispose();
    _dateWorker?.dispose();
    _list.dispose();
    _edgeHint.dispose();
    _titleOpacity.dispose();
    super.dispose();
  }

  int _entryCount(int page) {
    final date = _controller.dateForPage(page);
    return _controller.lessonsOn(date).length +
        _controller.examsOn(date).length;
  }

  double _heightFor(int page) {
    final count = _entryCount(page);
    final date = _controller.dateForPage(page);
    final hasTodos =
        Get.isRegistered<LocalTodoRepository>() &&
        Get.find<LocalTodoRepository>().on(date).isNotEmpty;
    return _headerHeight +
        (count == 0 ? _emptyHeight : count * _entryHeight) +
        _dayGap +
        (hasTodos ? _todoStripHeight : 0);
  }

  /// 课表或天数没变时复用上一次的高度表。
  void _ensureLayout() {
    final key = (_controller.activeTimetable, _controller.dayPageCount);
    if (_layoutKey == key) return;
    _layoutKey = key;
    _rebuildLayout();
  }

  void _rebuildLayout() {
    final count = _controller.dayPageCount;
    _heights = List<double>.filled(count, 0);
    _offsets = List<double>.filled(count, 0);
    var offset = 0.0;
    for (var page = 0; page < count; page++) {
      _heights[page] = _heightFor(page);
      _offsets[page] = offset;
      offset += _heights[page];
    }
  }

  int _pageAtOffset(double offset) {
    var low = 0;
    var high = _offsets.length - 1;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (_offsets[mid] <= offset) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  void _onScroll() {
    if (_syncing || !_list.hasClients || _offsets.isEmpty) return;
    final position = _list.position;
    final offset =
        position.pixels.clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ) -
        _listTopPadding;
    final leadingPage = _pageAtOffset(offset);
    final hiddenFraction = ((offset - _offsets[leadingPage]) / _headerHeight)
        .clamp(0.0, 1.0);
    _titleOpacity.value = 1 - hiddenFraction;
    if (leadingPage != _leadingPage) {
      setState(() => _leadingPage = leadingPage);
    }

    // 标题在顶边只被部分遮住时保留当前日期，避免来回滚动时反复切换。
    final coveredPage = _pageAtOffset(offset - _headerHeight);
    final page = _activePage.clamp(coveredPage, leadingPage);
    if (page != _activePage) {
      _activePage = page;
      _controller.selectDateOnly(_controller.dateForPage(page));
    }
  }

  void _jumpToPage(int page, {bool animate = true}) {
    if (page < 0 || page >= _offsets.length) return;
    // 内容尚未测量（第一帧或视图切换中）时滚动范围还是 0，直接跳会落到开头。
    final ready =
        _list.hasClients &&
        _list.position.hasContentDimensions &&
        _list.position.maxScrollExtent > 0;
    if (!ready) {
      if (_jumpRetries++ < _maxRetries) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _jumpToPage(page, animate: false);
        });
      }
      return;
    }
    _jumpRetries = 0;
    // 区块起点正好贴住视口顶部（偏移里已经包含列表内边距）。
    final target = (_offsets[page] + _listTopPadding).clamp(
      _list.position.minScrollExtent,
      _list.position.maxScrollExtent,
    );
    _scrollTo(target, animate: animate);
  }

  void _scrollTo(double target, {required bool animate}) {
    _lastPull = null;
    _pullDistance = 0;
    _updateEdgeHint();
    _syncing = true;
    _titleOpacity.value = 1;
    if (animate) {
      _list
          .animateTo(
            target,
            duration: AppMotion.of(context, AppMotion.medium),
            curve: AppMotion.emphasized,
          )
          .whenComplete(() {
            if (!mounted) return;
            _syncing = false;
            // 以落点为准回读一次，保证顶栏日期与列表位置一致。
            _onScroll();
          });
    } else {
      _list.jumpTo(target);
      _syncing = false;
      _onScroll();
    }
  }

  bool _trackEdgePull(ScrollNotification notification) {
    if (_syncing || notification.depth != 0) return false;
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final metrics = notification.metrics;
      final edge = metrics.pixels.clamp(
        metrics.minScrollExtent,
        metrics.maxScrollExtent,
      );
      _pullDistance = metrics.pixels - edge;
      if (!metrics.atEdge && !metrics.outOfRange) _lastPull = null;
      _updateEdgeHint();
    }
    return false;
  }

  void _updateEdgeHint() {
    final edge = _pullDistance == 0
        ? _lastPull
        : (_pullDistance < 0 ? _DayEdge.top : _DayEdge.bottom);
    if (edge == null) {
      _edgeHint.value = null;
      return;
    }
    final destination = edge == _DayEdge.top ? '跳到底部' : '回到顶部';
    final reached = _pullDistance.abs() >= _minEdgePull;
    final text = reached && edge == _lastPull
        ? '松手$destination'
        : reached || edge == _lastPull
        ? '再拉一次$destination'
        : '继续往外拉';
    _edgeHint.value = (edge, text);
  }

  void _finishEdgePull() {
    final pull = _pullDistance <= -_minEdgePull
        ? _DayEdge.top
        : _pullDistance >= _minEdgePull
        ? _DayEdge.bottom
        : null;
    final shouldJump = pull != null && _lastPull == pull;
    _pullDistance = 0;
    if (pull != null) _lastPull = shouldJump ? null : pull;
    _updateEdgeHint();
    if (!shouldJump) return;
    // 等手势结束后滚动，避免与松手时的回弹争用滚动位置。
    Future<void>.microtask(() {
      if (!mounted || !_list.hasClients || _syncing) return;
      final position = _list.position;
      // 日程的高度不一，使用已计算的区块高度求出准确的列表末尾。
      final bottom = math.max(
        position.minScrollExtent,
        _offsets.last +
            _heights.last +
            _listTopPadding +
            MediaQuery.paddingOf(context).bottom +
            _listBottomGap -
            position.viewportDimension,
      );
      _scrollTo(
        pull == _DayEdge.top ? bottom : position.minScrollExtent,
        animate: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = _controller.dayPageCount;
    // Scaffold 的 extendBody 已把底栏高度算进 MediaQuery.padding.bottom。
    final bottomBar = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = bottomBar + _listBottomGap;

    return Listener(
      onPointerDown: (_) => _pullDistance = 0,
      onPointerUp: (_) => _finishEdgePull(),
      onPointerCancel: (_) {
        _lastPull = null;
        _pullDistance = 0;
        _updateEdgeHint();
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _trackEdgePull,
        child: Stack(
          key: const ValueKey('schedule-day-view'),
          children: [
            ListView.builder(
              key: const ValueKey('schedule-day-list'),
              controller: _list,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.only(
                top: _listTopPadding,
                bottom: bottomPadding,
              ),
              itemCount: count,
              // 长距离滚动时按已知高度定位，跳过视口之外的日期。
              itemExtentBuilder: (page, _) =>
                  page < _heights.length ? _heights[page] : null,
              itemBuilder: (context, page) {
                final pageDate = _controller.dateForPage(page);
                return _DaySection(
                  key: ValueKey(
                    'schedule-day-section-'
                    '${pageDate.year}${pageDate.month}${pageDate.day}',
                  ),
                  date: pageDate,
                  controller: _controller,
                  colorScheme: widget.colorScheme,
                  saturation: widget.saturation,
                  isToday: pageDate == _controller.today,
                  isWeekend: pageDate.weekday >= DateTime.saturday,
                  titleOpacity: page == _leadingPage ? _titleOpacity : null,
                  isLastPage: page == count - 1,
                );
              },
            ),
            // 顶部虚化：只用渐变淡出，不用整宽模糊（模糊层在滚动时非常耗性能）。
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 14,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey('schedule-day-top-scrim'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colors.canvas.withValues(alpha: 0.94),
                        context.colors.canvas.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 底部虚化：内容滚到底栏后面时逐渐淡出。
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottomBar + 40,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey('schedule-day-bottom-scrim'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colors.canvas.withValues(alpha: 0),
                        context.colors.canvas.withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ValueListenableBuilder<(_DayEdge, String)?>(
                  valueListenable: _edgeHint,
                  builder: (context, hint, _) {
                    if (hint == null) return const SizedBox.shrink();
                    final (edge, label) = hint;
                    final atTop = edge == _DayEdge.top;
                    return AnimatedBuilder(
                      animation: _list,
                      child: Semantics(
                        liveRegion: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                      ),
                      builder: (context, child) {
                        if (!_list.hasClients) return const SizedBox.shrink();
                        final position = _list.position;
                        final gap = atTop
                            ? position.minScrollExtent - position.pixels
                            : position.pixels - position.maxScrollExtent;
                        if (gap < 16) {
                          return const SizedBox.shrink();
                        }
                        return Stack(
                          children: [
                            Positioned(
                              top: atTop ? _listTopPadding : null,
                              bottom: atTop ? null : bottomPadding,
                              left: AppSpace.md,
                              right: AppSpace.md,
                              height: gap,
                              child: Center(child: child),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayChip extends StatelessWidget {
  const _TodayChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        '今天',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 一天：小标题 + 一条连续的时间轴。
///
/// 轨道从区块顶部一直画到底部，缺口（两节课之间、没课的天、周末）用虚线，
/// 站点覆盖的位置用实线，所以虚线永远与实线共线。
class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.date,
    required this.controller,
    required this.colorScheme,
    required this.saturation,
    required this.isToday,
    required this.isWeekend,
    required this.titleOpacity,
    required this.isLastPage,
    super.key,
  });

  final DateTime date;
  final ScheduleController controller;
  final CourseColorScheme colorScheme;
  final double saturation;
  final bool isToday;
  final bool isWeekend;

  final ValueListenable<double>? titleOpacity;
  final bool isLastPage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    // lessonsOn 已经按开始时间排好序，直接用，不再每次重建都复制排序。
    final lessons = controller.lessonsOn(date);
    final exams = controller.examsOn(date);
    final entries = lessons.length + exams.length;
    final hasClass = entries > 0;
    final todos = Get.isRegistered<LocalTodoRepository>()
        ? Get.find<LocalTodoRepository>().on(date)
        : const <TodoItem>[];
    final todoHeight = todos.isEmpty ? 0.0 : _todoStripHeight;
    final total =
        _headerHeight +
        (hasClass ? entries * _entryHeight : _emptyHeight) +
        _dayGap +
        todoHeight;

    return SizedBox(
      height: total,
      child: Stack(
        children: [
          // 轨道：整段连接线，缺口处为虚线。
          Positioned(
            left: _railCenter - _railTrackWidth / 2,
            top: 0,
            bottom: 0,
            width: _railTrackWidth,
            child: CustomPaint(
              key: ValueKey(
                'schedule-day-track-${date.year}${date.month}${date.day}',
              ),
              painter: _RailPainter(
                color: hasClass
                    ? colors.line
                    : colors.line.withValues(alpha: 0.72),
                start: _headerHeight + todoHeight + _entryHeight / 2,
                unit: _entryHeight,
                count: entries,
                // 最后一天不再向下延续。
                end: isLastPage && !hasClass
                    ? _headerHeight + todoHeight
                    : null,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DayTitle(
                date: date,
                isToday: isToday,
                isWeekend: isWeekend,
                entryCount: entries,
                opacity: titleOpacity,
              ),
              if (todos.isNotEmpty)
                _DayTodoStrip(
                  key: ValueKey(
                    'schedule-day-todo-'
                    '${date.year}${date.month}${date.day}',
                  ),
                  date: date,
                  todos: todos,
                ),
              for (final lesson in lessons)
                SizedBox(
                  height: _entryHeight,
                  child: _EntryRow(
                    leading: _hm(lesson.startMinute),
                    trailing: _hm(lesson.endMinute),
                    dotColor: CoursePalette.of(
                      context,
                      lesson.colorIndex,
                      colorScheme,
                      saturation,
                    ).foreground,
                    child: _LessonCard(
                      lesson: lesson,
                      date: date,
                      colorIndex: lesson.colorIndex,
                      colorScheme: colorScheme,
                      saturation: saturation,
                    ),
                  ),
                ),
              for (final exam in exams)
                SizedBox(
                  height: _entryHeight,
                  child: _EntryRow(
                    leading: exam.hasTime
                        ? exam.timeLabel.split('–').first
                        : '待定',
                    trailing: exam.hasTime
                        ? exam.timeLabel.split('–').last
                        : '',
                    dotColor: colors.accent,
                    child: _ExamCard(
                      exam: exam,
                      colorIndex:
                          controller.activeTimetable?.examColorIndex(exam) ?? 0,
                      colorScheme: colorScheme,
                      saturation: saturation,
                    ),
                  ),
                ),
            ],
          ),
          // 没课 / 周末：轨道已是虚线，这里补一句说明，且不参与列高计算。
          if (!hasClass)
            Positioned(
              left: _railCenter + 12,
              top: _headerHeight + todoHeight - 4,
              right: 20,
              child: IgnorePointer(
                child: Text(
                  isWeekend ? '周末 · 没有课' : '这天没有课',
                  key: const ValueKey('schedule-day-empty'),
                  style: text.bodySmall?.copyWith(color: colors.inkFaint),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _hm(int minuteOfDay) {
    final hour = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
    final minute = (minuteOfDay % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _DayTitle extends StatelessWidget {
  const _DayTitle({
    required this.date,
    required this.isToday,
    required this.isWeekend,
    required this.entryCount,
    required this.opacity,
  });

  final DateTime date;
  final bool isToday;
  final bool isWeekend;
  final int entryCount;
  final ValueListenable<double>? opacity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final title = Row(
      key: const ValueKey('schedule-day-title-shell'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${date.month}月${date.day}日',
          key: const ValueKey('schedule-day-title'),
          style: text.titleSmall?.copyWith(
            color: isWeekend && !isToday ? colors.inkMuted : colors.ink,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '周${_weekdayLabels[date.weekday - 1]}',
          style: text.labelSmall?.copyWith(color: colors.inkMuted),
        ),
        if (isToday) ...[const SizedBox(width: 6), const _TodayChip()],
        const Spacer(),
        Text(
          entryCount == 0 ? '空闲' : '$entryCount 项安排',
          style: text.labelSmall?.copyWith(color: colors.inkFaint),
        ),
      ],
    );
    final fade = opacity;
    return SizedBox(
      height: _headerHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: fade == null || AppMotion.reduced(context)
            ? title
            : ValueListenableBuilder<double>(
                valueListenable: fade,
                child: title,
                builder: (context, opacity, child) => Opacity(
                  key: const ValueKey('schedule-day-title-fade'),
                  opacity: opacity,
                  child: child,
                ),
              ),
      ),
    );
  }
}

/// 某一天的待办条：显示第一条待办与总数，点击进入待办页。
class _DayTodoStrip extends StatelessWidget {
  const _DayTodoStrip({required this.date, required this.todos, super.key});

  final DateTime date;
  final List<TodoItem> todos;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final first = todos.first;
    return SizedBox(
      height: _todoStripHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_railCenter + 12, 0, 20, 6),
        child: Pressable(
          onTap: () => Get.find<ShellController>().selectSection(
            ShellController.todoSection,
          ),
          semanticLabel: '${date.month}月${date.day}日，${todos.length}项待办，打开待办',
          borderRadius: BorderRadius.circular(AppRadius.sm),
          color: colors.accentSoft,
          pressedColor: colors.accent.withValues(alpha: 0.16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Icon(
                  first.important ? AppIcons.flagFill : AppIcons.todo,
                  size: 13,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: StrikeText(
                    first.title,
                    maxLines: 1,
                    struck: first.done,
                    strikeColor: colors.inkFaint,
                    style: text.labelSmall?.copyWith(
                      color: first.done ? colors.inkFaint : colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (todos.length > 1) ...[
                  const SizedBox(width: 6),
                  Text(
                    '+${todos.length - 1}',
                    style: text.labelSmall?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 一行：左侧时间、中间轨道上的站点、右侧卡片。
class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.leading,
    required this.trailing,
    required this.dotColor,
    required this.child,
  });

  final String leading;
  final String trailing;
  final Color dotColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _railTimeWidth,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  leading,
                  style: text.labelMedium?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (trailing.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    trailing,
                    style: text.labelSmall?.copyWith(
                      color: colors.inkFaint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: _railGap),
        SizedBox(
          width: _railTrackWidth,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: _entryHeight / 2 - 6),
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.canvas, width: 2),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: _railGap),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 20, top: 6, bottom: 6),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// 轨道画笔：从 [start] 起按 [unit] 间距画站点，站点之间是实线；
/// 其余部分（开头、结尾、没课的天）画虚线。
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.color,
    required this.start,
    required this.unit,
    required this.count,
    this.end,
  }) : assert(count >= 0);

  final Color color;

  /// 第一个站点中心相对区块顶部的位置。
  final double start;

  /// 相邻站点的间距。
  final double unit;

  /// 站点数量。
  final int count;

  /// 轨道在距顶部多远结束；为 null 时画到底。
  final double? end;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final bottom = end ?? size.height;
    if (bottom <= 0) return;

    if (count == 0) {
      _dashed(canvas, x, 0, bottom);
      return;
    }

    final firstTop = start - unit / 2;
    final lastBottom = start + (count - 1) * unit + unit / 2;

    // 开头到第一个站点之间。
    if (firstTop > 0) _dashed(canvas, x, 0, math.min(firstTop, bottom));
    // 站点之间是连续实线。
    final solidStart = math.max(firstTop, 0.0);
    final solidEnd = math.min(lastBottom, bottom);
    if (solidEnd > solidStart) {
      canvas.drawLine(
        Offset(x, solidStart),
        Offset(x, solidEnd),
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    // 最后一个站点之后，直到下一天或本区块底部。
    if (lastBottom < bottom) _dashed(canvas, x, lastBottom, bottom);
  }

  void _dashed(Canvas canvas, double x, double from, double to) {
    if (to <= from) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 4.0;
    const gap = 5.0;
    var y = from;
    while (y < to) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + dash, to)), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_RailPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.start != start ||
      oldDelegate.unit != unit ||
      oldDelegate.count != count ||
      oldDelegate.end != end;
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.date,
    required this.colorIndex,
    required this.colorScheme,
    required this.saturation,
  });

  final LessonOccurrence lesson;
  final DateTime date;
  final int colorIndex;
  final CourseColorScheme colorScheme;
  final double saturation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tone = CoursePalette.of(context, colorIndex, colorScheme, saturation);
    final periods = lesson.startPeriod == lesson.endPeriod
        ? '第 ${lesson.startPeriod} 节'
        : '第 ${lesson.startPeriod}–${lesson.endPeriod} 节';
    final details = [
      periods,
      if (lesson.location.trim().isNotEmpty) lesson.location.trim(),
      if (lesson.teacher.trim().isNotEmpty) lesson.teacher.trim(),
    ].join(' · ');

    return Pressable(
      key: ValueKey('schedule-day-lesson-${lesson.id}'),
      onTap: () => showLessonDialog(context, lesson, date: date),
      color: tone.background,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      semanticLabel: '${lesson.courseName}，$details',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              lesson.courseName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(
                color: tone.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              details,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(
                color: tone.foreground.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({
    required this.exam,
    required this.colorIndex,
    required this.colorScheme,
    required this.saturation,
  });

  final TimetableExam exam;
  final int colorIndex;
  final CourseColorScheme colorScheme;
  final double saturation;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final details = [
      if (exam.location.trim().isNotEmpty) exam.location.trim(),
      if (exam.seat.trim().isNotEmpty) '座位 ${exam.seat.trim()}',
    ].join(' · ');

    return Pressable(
      key: ValueKey('schedule-day-exam-${exam.id}'),
      onTap: () => showExamDialog(context, exam, colorIndex: colorIndex),
      color: colors.accentSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      semanticLabel:
          '考试，${exam.courseName}${details.isEmpty ? '' : '，$details'}',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(AppIcons.calendarCheck, size: 14, color: colors.accent),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '考试 · ${exam.courseName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                details,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: colors.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
