import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/features/schedule/controllers/schedule_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 以本周周一为第一教学周，保证显示的就是当前周；只保留日期部分。
final _now = DateTime.now();
final _monday = DateTime(_now.year, _now.month, _now.day - (_now.weekday - 1));

SemesterConfig _config() => SemesterConfig(
  name: '示例学期',
  week1Monday: _monday,
  weekCount: 18,
  periodStartTimes: const [
    '08:00',
    '08:55',
    '10:00',
    '10:55',
    '14:00',
    '14:55',
  ],
  periodDurationMinutes: 45,
);

List<TimetableRule> _rules() => [
  TimetableRule(
    id: 'R1',
    courseId: 'C1',
    name: '示例课程甲',
    weekday: 1,
    weeks: const [1, 2, 3, 4, 5],
    startPeriod: 1,
    endPeriod: 2,
    location: '示例教室',
  ),
  TimetableRule(
    id: 'R2',
    courseId: 'C2',
    name: '示例课程乙',
    weekday: 3,
    weeks: const [1, 2, 3, 4, 5],
    startPeriod: 3,
    endPeriod: 4,
  ),
];

Map<String, Object> _seeded() {
  final import = TimetableImport(_rules(), config: _config());
  return {
    'onboarding_completed': true,
    'local_timetables_v1': jsonEncode({
      'activeId': 't1',
      'tables': [
        {'id': 't1', ...import.toJson(), 'exams': <Object>[]},
      ],
    }),
  };
}

Future<ScheduleController> _boot(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(_seeded());
  await tester.pumpWidget(const QingheApp());
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('nav-schedule')));
  await tester.pumpAndSettle();
  return Get.find<ScheduleController>();
}

void main() {
  tearDown(Get.reset);

  testWidgets('默认是周视图，顶部提供日/周切换', (tester) async {
    await _boot(tester);

    expect(
      find.byKey(const ValueKey('schedule-view-switcher')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('schedule-view-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-view-day')), findsOneWidget);
    // 月视图已移除。
    expect(find.byKey(const ValueKey('schedule-view-month')), findsNothing);
    // 周视图显示整周课程。
    expect(find.text('示例课程甲'), findsOneWidget);
    expect(find.text('示例课程乙'), findsOneWidget);
  });

  testWidgets('窄屏大字号下跨月周的每列显示各自的月日', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final controller = await _boot(tester);
    final week = controller.weekSlots!.firstWhere(
      (slot) => slot.monday.month != slot.sunday.month,
    );
    controller.goToTeachingWeek(week.week);
    await tester.pumpAndSettle();

    final cornerMonth = find.byKey(const ValueKey('schedule-rail-month'));
    expect(tester.widget<Text>(cornerMonth).data, '${week.monday.month}月');
    for (final date in controller.days) {
      final label =
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.day.toString().padLeft(2, '0')}';
      final dateLabel = find.text(label);
      expect(dateLabel, findsOneWidget);
      final theme = Theme.of(tester.element(dateLabel));
      expect(
        tester.widget<Text>(dateLabel).style?.fontSize,
        theme.textTheme.labelSmall?.fontSize,
      );
    }
    controller.nextWeek();
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(cornerMonth).data, '${week.sunday.month}月');
    expect(tester.takeException(), isNull);
  });

  testWidgets('日视图是一整条时间线：所有天都带小标题，没课的天画虚线', (tester) async {
    final controller = await _boot(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    // 时间是整学期的连续列表，不是一天一页；也不复用节次网格与星期表头。
    expect(find.byKey(const ValueKey('schedule-day-view')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-day-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-grid')), findsNothing);
    expect(find.byKey(const ValueKey('schedule-rail-month')), findsNothing);

    // 列表里每天都有小标题，没课的天给出虚线占位。
    expect(find.byKey(const ValueKey('schedule-day-title')), findsWidgets);
    expect(find.byKey(const ValueKey('schedule-day-empty')), findsWidgets);

    // 顶栏大标题是当天日期。
    final today = controller.today;
    final heading = tester.widget<Text>(
      find.byKey(const ValueKey('schedule-day-label')),
    );
    expect(heading.data, '${today.month}月${today.day}日');
  });

  testWidgets('进入日视图时列表停在今天所在的那一天', (tester) async {
    final controller = await _boot(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    final today = controller.today;
    final section = find.byKey(
      ValueKey('schedule-day-section-${today.year}${today.month}${today.day}'),
    );
    expect(section, findsOneWidget);
    final listTop = tester
        .getRect(find.byKey(const ValueKey('schedule-day-list')))
        .top;
    // 今天的区块应该停在内容区顶部，而不是学期开头。
    expect(tester.getRect(section).top, closeTo(listTop, 4));
    // 日期轴已经移除。
    expect(find.byKey(const ValueKey('schedule-day-axis')), findsNothing);
  });

  testWidgets('周视图左右滑动切周，页面跟手翻动而不是瞬移', (tester) async {
    final controller = await _boot(tester);
    final start = controller.weekStart.value;
    final pages = find.byKey(const ValueKey('schedule-week-pages'));
    expect(pages, findsOneWidget);

    // 拖动一小段但不够翻页：页面已经跟着手移动，周次还没变。
    final gesture = await tester.startGesture(tester.getCenter(pages));
    // 先越过触摸阈值，再继续拖动，页面才会跟手移动。
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(controller.weekStart.value, start);
    final pageController = tester
        .widget<PageView>(
          find.descendant(of: pages, matching: find.byType(PageView)).first,
        )
        .controller!;
    expect(pageController.page, greaterThan(0.1));
    expect(pageController.page, lessThan(1.0));
    await gesture.up();
    await tester.pumpAndSettle();
    // 拖动不够一页，松手回到原来的一周。
    expect(controller.weekStart.value, start);
    expect(pageController.page, closeTo(0, 0.01));

    // 向右回翻前，先向左快速翻一页。
    await tester.fling(pages, const Offset(-320, 0), 1200);
    await tester.pumpAndSettle();
    expect(controller.weekStart.value, start.add(const Duration(days: 7)));

    // 向右回翻。
    await tester.fling(pages, const Offset(320, 0), 1200);
    await tester.pumpAndSettle();
    expect(controller.weekStart.value, start);

    // 轻微抖动不会切周。
    await tester.drag(pages, const Offset(-20, 0));
    await tester.pumpAndSettle();
    expect(controller.weekStart.value, start);
  });

  testWidgets('切回周视图时显示回整周课程', (tester) async {
    final controller = await _boot(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-view-week')));
    await tester.pumpAndSettle();

    expect(find.text('示例课程甲'), findsOneWidget);
    expect(find.text('示例课程乙'), findsOneWidget);
    expect(controller.viewMode.value, ScheduleViewMode.week);
  });

  testWidgets('日视图顶部按钮打开日历抽屉，点某天跳到那天', (tester) async {
    final controller = await _boot(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('schedule-week-button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('schedule-calendar-sheet')),
      findsOneWidget,
    );
    expect(find.text('选择日期'), findsOneWidget);

    // 点本周周一，抽屉关闭并跳到那天。
    final mondayCell = find.byKey(
      ValueKey(
        'schedule-calendar-day-${_monday.year}${_monday.month}${_monday.day}',
      ),
    );
    expect(mondayCell, findsOneWidget);
    await tester.tap(mondayCell);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('schedule-calendar-sheet')), findsNothing);
    expect(controller.viewMode.value, ScheduleViewMode.day);
    expect(controller.selectedDate.value, _monday);
    expect(
      find.byKey(
        ValueKey(
          'schedule-day-section-${_monday.year}${_monday.month}${_monday.day}',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('日课表在回弹空白里显示文字提示并支持双向跳转', (tester) async {
    final controller = await _boot(tester);
    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    final list = find.byKey(const ValueKey('schedule-day-list'));
    final position = tester.widget<ListView>(list).controller!.position;
    expect(position.physics, isA<BouncingScrollPhysics>());
    Finder section(DateTime date) => find.byKey(
      ValueKey('schedule-day-section-${date.year}${date.month}${date.day}'),
    );
    Finder emptyDay(DateTime date) => find.descendant(
      of: section(date),
      matching: find.byKey(const ValueKey('schedule-day-empty')),
    );
    Future<void> pull(double dy) async {
      await tester.drag(list, Offset(0, dy));
      await tester.pumpAndSettle();
    }

    Future<TestGesture> startPull(double dy) async {
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(Offset(0, dy / 2));
      await tester.pump();
      await gesture.moveBy(Offset(0, dy / 2));
      await tester.pump();
      return gesture;
    }

    final first = _monday.subtract(const Duration(days: 3));
    final last = _monday.add(Duration(days: _config().weekCount * 7 + 2));
    expect(controller.dayRangeStart, first);
    expect(controller.dayRangeEnd, last);

    position.jumpTo(position.minScrollExtent);
    await tester.pump();
    expect(emptyDay(first), findsOneWidget);
    final firstPull = await startPull(120);
    expect(position.pixels, lessThan(position.minScrollExtent));
    final topHint = find.text('再拉一次跳到底部');
    expect(
      tester.getTopLeft(topHint).dy,
      greaterThan(tester.getTopLeft(list).dy),
    );
    expect(
      tester.getBottomLeft(topHint).dy,
      lessThan(tester.getTopLeft(section(first)).dy),
    );
    await firstPull.up();
    await tester.pumpAndSettle();
    expect(position.pixels, position.minScrollExtent);
    expect(find.text('再拉一次跳到底部'), findsNothing);

    // 滚回内容区会重置连续拉动的计数。
    await pull(-100);
    expect(find.text('再拉一次跳到底部'), findsNothing);
    position.jumpTo(position.minScrollExtent);
    await tester.pump();
    await pull(100);
    expect(position.pixels, position.minScrollExtent);

    final secondPull = await startPull(120);
    expect(find.text('松手跳到底部'), findsOneWidget);
    await secondPull.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(position.pixels, greaterThan(position.minScrollExtent));
    expect(position.pixels, lessThan(position.maxScrollExtent));
    await tester.pumpAndSettle();
    expect(position.pixels, position.maxScrollExtent);
    expect(emptyDay(last), findsOneWidget);
    final bottomPull = await startPull(-120);
    expect(position.pixels, greaterThan(position.maxScrollExtent));
    final bottomHint = find.text('再拉一次回到顶部');
    expect(
      tester.getTopLeft(bottomHint).dy,
      greaterThan(tester.getBottomLeft(section(last)).dy),
    );
    final bottomPadding = tester
        .widget<ListView>(list)
        .padding!
        .resolve(TextDirection.ltr)
        .bottom;
    expect(
      tester.getBottomLeft(bottomHint).dy,
      lessThan(tester.getBottomLeft(list).dy - bottomPadding),
    );
    await bottomPull.up();
    await tester.pumpAndSettle();
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('再拉一次回到顶部'), findsNothing);
    final returnPull = await startPull(-120);
    expect(find.text('松手回到顶部'), findsOneWidget);
    await returnPull.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(position.pixels, greaterThan(position.minScrollExtent));
    expect(position.pixels, lessThan(position.maxScrollExtent));
    await tester.pumpAndSettle();
    expect(position.pixels, position.minScrollExtent);
  });

  testWidgets('日视图小标题随滚动淡出和恢复，顶栏日期留在原位', (tester) async {
    final controller = await _boot(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    final list = find.byKey(const ValueKey('schedule-day-list'));
    final position = tester.widget<ListView>(list).controller!.position;
    final start = position.pixels;
    final today = controller.today;
    final section = find.byKey(
      ValueKey('schedule-day-section-${today.year}${today.month}${today.day}'),
    );
    final title = find.descendant(
      of: section,
      matching: find.byKey(const ValueKey('schedule-day-title')),
    );
    final fade = find.descendant(
      of: section,
      matching: find.byKey(const ValueKey('schedule-day-title-fade')),
    );
    double opacity() => tester.widget<Opacity>(fade).opacity;
    final topTitle = find.byKey(const ValueKey('schedule-day-label'));
    final topPosition = tester.getTopLeft(topTitle);
    final titleRect = tester.getRect(title);
    expect(opacity(), 1);

    position.jumpTo(start + 17);
    await tester.pump();
    expect(opacity(), closeTo(0.5, 0.01));
    expect(tester.getRect(title), titleRect.shift(const Offset(0, -17)));
    expect(tester.getTopLeft(topTitle), topPosition);
    expect(tester.widget<Text>(topTitle).data, '${today.month}月${today.day}日');

    position.jumpTo(start + 34);
    await tester.pump();
    expect(opacity(), 0);

    position.jumpTo(start + 17);
    await tester.pump();
    expect(opacity(), closeTo(0.5, 0.01));

    position.jumpTo(start);
    await tester.pump();
    expect(opacity(), 1);
    expect(tester.getRect(title), titleRect);
  });

  testWidgets('下一天标题完全滑出后顶栏文字直接切换', (tester) async {
    final controller = await _boot(tester);
    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();

    final currentDay = controller.displayedDate;
    final nextDay = DateUtils.addDaysToDate(currentDay, 1);
    final list = find.byKey(const ValueKey('schedule-day-list'));
    final position = tester.widget<ListView>(list).controller!.position;
    final listTop = tester.getTopLeft(list).dy;
    final dateSection = find.byKey(
      ValueKey(
        'schedule-day-section-${nextDay.year}${nextDay.month}${nextDay.day}',
      ),
    );
    final nextSubtitle = find.descendant(
      of: dateSection,
      matching: find.byKey(const ValueKey('schedule-day-title-shell')),
    );
    final startsCovering =
        position.pixels + tester.getTopLeft(dateSection).dy - listTop;
    final fullyCovered =
        position.pixels + tester.getBottomLeft(nextSubtitle).dy - listTop;
    final heading = find.byKey(const ValueKey('schedule-day-label'));
    String label(DateTime date) => '${date.month}月${date.day}日';

    position.jumpTo(fullyCovered - 1);
    await tester.pump();
    expect(controller.displayedDate, currentDay);
    expect(tester.widget<Text>(heading).data, label(currentDay));

    position.jumpTo(fullyCovered + 1);
    await tester.pump();
    expect(controller.displayedDate, nextDay);
    expect(heading, findsOneWidget);
    expect(tester.widget<Text>(heading).data, label(nextDay));

    position.jumpTo(fullyCovered - 1);
    await tester.pump();
    expect(controller.displayedDate, nextDay);

    position.jumpTo(startsCovering - 1);
    await tester.pump();
    expect(controller.displayedDate, currentDay);
    expect(tester.widget<Text>(heading).data, label(currentDay));
  });
}
