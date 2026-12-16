import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/app/widgets/strike_text.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/data/repositories/local_todo_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();
final _today = DateTime(_now.year, _now.month, _now.day);
final _monday = DateTime(_now.year, _now.month, _now.day - (_now.weekday - 1));

SemesterConfig _config() => SemesterConfig(
  name: '示例学期',
  week1Monday: _monday,
  weekCount: 18,
  periodStartTimes: const ['08:00', '08:55', '10:00', '10:55', '14:00'],
  periodDurationMinutes: 45,
);

List<TimetableRule> _rules() => [
  TimetableRule(
    id: 'R1',
    courseId: 'C1',
    name: '示例课程甲',
    weekday: 1,
    weeks: const [1, 2, 3],
    startPeriod: 1,
    endPeriod: 2,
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

Future<void> _bootSchedule(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(_seeded());
  await tester.pumpWidget(const QingheApp());
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('nav-schedule')));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  test('待办仓库按日期读取并支持持久化、完成与删除', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalTodoRepository();
    await repo.load();

    final added = await repo.add(
      title: '交作业',
      date: _today,
      time: '14:30',
      important: true,
    );
    expect(added, isNotNull);
    await repo.add(title: '复习', date: _today);
    expect(repo.on(_today), hasLength(2));
    expect(
      repo.on(_today).firstWhere((item) => item.time.isNotEmpty).time,
      '14:30',
    );
    expect(repo.on(_today).first.important, isTrue);

    final reloaded = LocalTodoRepository();
    await reloaded.load();
    expect(reloaded.items, hasLength(2));
    final id = reloaded.items.first.id;
    await reloaded.toggle(id);
    expect(reloaded.items.firstWhere((item) => item.id == id).done, isTrue);
    await reloaded.toggleImportant(id);
    expect(
      reloaded.items.firstWhere((item) => item.id == id).important,
      isTrue,
    );
    await reloaded.remove(id);
    expect(reloaded.items, hasLength(1));
  });

  testWidgets('添加待办后同步显示在周课表和日课表', (tester) async {
    await _bootSchedule(tester);

    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    expect(find.text('待办'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '准备课堂展示',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('准备课堂展示'), findsOneWidget);
    expect(Get.find<LocalTodoRepository>().on(_today).single.title, '准备课堂展示');

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();

    final dayKey = '${_today.year}${_today.month}${_today.day}';
    expect(find.byKey(ValueKey('schedule-todo-day-$dayKey')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('schedule-day-todo-$dayKey')), findsOneWidget);
    expect(find.text('准备课堂展示'), findsOneWidget);
  });

  testWidgets('切换周次与点击课表不再触发系统声音或振动', (tester) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _bootSchedule(tester);
    expect(AppTheme.light.tooltipTheme.enableFeedback, isFalse);
    calls.clear();

    await tester.tap(find.byKey(const ValueKey('schedule-week-button')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    final feedback = calls.where(
      (call) =>
          call.method == 'HapticFeedback.vibrate' ||
          call.method == 'SystemSound.play',
    );
    expect(feedback, isEmpty);
  });

  testWidgets('课表设置不再提供待办入口，待办只在主导航打开', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('schedule-settings-todos')), findsNothing);
    expect(find.text('待办事项'), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('todo-scroll')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-add-button')), findsOneWidget);
    expect(find.text('今天还没有待办'), findsNothing);
    expect(find.text('把要做的事放进今天的节奏'), findsNothing);
    // 没有待办时顶部日期卡片照常显示，并且带底色。
    expect(find.byKey(const ValueKey('todo-overview-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-week-rhythm')), findsOneWidget);
  });

  testWidgets('课表里的待办标记会切回主导航的待办标签', (tester) async {
    await _bootSchedule(tester);
    final repo = Get.find<LocalTodoRepository>();
    await repo.add(title: '写作业', date: _today);
    await tester.pumpAndSettle();

    final dayKey = '${_today.year}${_today.month}${_today.day}';
    await tester.tap(find.byKey(ValueKey('schedule-todo-day-$dayKey')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('todo-scroll')), findsOneWidget);
    expect(find.text('写作业'), findsOneWidget);
  });

  testWidgets('待办页支持筛选、重要标记与滑动删除撤销', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '准备课堂展示',
    );
    await tester.pump();
    final importantToggle = find.byKey(const ValueKey('todo-important-toggle'));
    await tester.ensureVisible(importantToggle);
    await tester.pumpAndSettle();
    await tester.tap(importantToggle);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTodoRepository>();
    final id = repo.items.single.id;
    expect(repo.items.single.important, isTrue);
    expect(find.byKey(ValueKey('todo-important-$id')), findsOneWidget);
    // 有待办时卡片只保留一周节奏，不再显示文字与进度环。
    expect(find.byKey(const ValueKey('todo-overview-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-overview-title')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byKey(const ValueKey('todo-filter-active')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-tile-$id')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('todo-filter-completed')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-tile-$id')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('todo-filter-all')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('todo-toggle-$id')));
    await tester.pumpAndSettle();
    expect(repo.items.single.done, isTrue);
    expect(
      tester
          .widget<StrikeText>(
            find.descendant(
              of: find.byKey(ValueKey('todo-tile-$id')),
              matching: find.byType(StrikeText),
            ),
          )
          .struck,
      isTrue,
    );
    expect(
      find.byKey(const ValueKey('todo-section-completed')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('todo-section-completed')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-tile-$id')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('todo-section-completed')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-tile-$id')), findsOneWidget);

    final row = find.byKey(ValueKey('todo-swipe-$id'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.drag(row, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-action-edit-$id')), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('todo-action-delete-$id')));
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(find.text('已删除「准备课堂展示」'), findsOneWidget);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(repo.items.single.done, isTrue);
  });

  testWidgets('待办左滑出现编辑与删除按钮，编辑会回填并保存修改', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '原来的待办',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTodoRepository>();
    final id = repo.items.single.id;
    expect(find.byKey(ValueKey('todo-delete-$id')), findsNothing);

    final row = find.byKey(ValueKey('todo-swipe-$id'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('todo-action-edit-$id')), findsOneWidget);
    await tester.drag(row, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(repo.items.single.done, isFalse);

    await tester.tap(find.byKey(ValueKey('todo-action-edit-$id')));
    await tester.pumpAndSettle();
    expect(find.text('编辑待办'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('todo-title-field')))
          .controller
          ?.text,
      '原来的待办',
    );

    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '修改后的待办',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();

    expect(repo.items.single.title, '修改后的待办');
    expect(find.text('修改后的待办'), findsOneWidget);
  });

  testWidgets('待办编辑页支持设置优先级和备注', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '写实验报告',
    );
    await tester.pump();

    await tester.ensureVisible(find.byKey(const ValueKey('todo-priority-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-priority-3')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('todo-note-field')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-note-field')),
      '带上实验手册',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTodoRepository>();
    final item = repo.items.single;
    expect(item.priority, 3);
    expect(item.note, '带上实验手册');
    expect(find.byKey(ValueKey('todo-note-${item.id}')), findsOneWidget);
    expect(find.text('高优先级'), findsOneWidget);
  });

  testWidgets('待办页与我的页大标题顶部对齐', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    final profileTop = tester
        .getTopLeft(find.byKey(const ValueKey('profile-page-title')))
        .dy;

    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    final todoTop = tester
        .getTopLeft(find.byKey(const ValueKey('todo-page-title')))
        .dy;
    expect(todoTop, closeTo(profileTop, 0.1));
  });

  testWidgets('待办添加按钮在右下角并打开新建页面', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();

    final fab = tester.getRect(find.byKey(const ValueKey('todo-add-button')));
    final scroll = tester.getRect(find.byKey(const ValueKey('todo-scroll')));
    expect(fab.center.dx, greaterThan(scroll.center.dx));
    expect(fab.center.dy, greaterThan(scroll.center.dy));

    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('todo-edit-scroll')), findsOneWidget);
    expect(find.text('新建待办'), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-title-field')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const ValueKey('todo-save-button')),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('todo-date-button')), findsOneWidget);
  });

  testWidgets('待办日期抽屉支持滚轮与快捷日期，确认后回填', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '明天交作业',
    );
    await tester.tap(find.byKey(const ValueKey('todo-date-button')));
    await tester.pumpAndSettle();

    expect(find.text('选择截止日期'), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-date-year-wheel')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-date-month-wheel')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-date-day-wheel')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('todo-date-quick-tomorrow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-date-confirm')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();
    final repo = Get.find<LocalTodoRepository>();
    final today = DateTime.now();
    final expected = DateTime(today.year, today.month, today.day + 1);
    expect(repo.items.single.date, expected);
  });

  testWidgets('勾选完成待办会触发震动，取消完成不触发', (tester) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '完成提示音',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTodoRepository>();
    final id = repo.items.single.id;
    calls.clear();
    await tester.tap(find.byKey(ValueKey('todo-toggle-$id')));
    await tester.pumpAndSettle();

    expect(repo.items.single.done, isTrue);
    expect(
      calls.where((call) => call.method == 'HapticFeedback.vibrate'),
      hasLength(1),
    );
    calls.clear();
    await tester.tap(find.byKey(ValueKey('todo-toggle-$id')));
    await tester.pumpAndSettle();
    expect(repo.items.single.done, isFalse);
    expect(
      calls.where((call) => call.method == 'HapticFeedback.vibrate'),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('待办日期覆盖十年并支持无日期，时间通过抽屉选择', (tester) async {
    await _bootSchedule(tester);
    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('todo-title-field')),
      '无日期待办',
    );

    await tester.tap(find.byKey(const ValueKey('todo-date-button')));
    await tester.pumpAndSettle();
    final yearWheel = find.descendant(
      of: find.byKey(const ValueKey('todo-date-year-wheel')),
      matching: find.byType(ListWheelScrollView),
    );
    final delegate =
        tester.widget<ListWheelScrollView>(yearWheel).childDelegate
            as ListWheelChildBuilderDelegate;
    expect(delegate.childCount, 11);
    await tester.tap(find.byKey(const ValueKey('todo-date-quick-none')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-date-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('无日期'), findsOneWidget);

    expect(find.byKey(const ValueKey('todo-time-field')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('todo-time-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('todo-time-hour-wheel')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('todo-time-minute-wheel')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('todo-time-quick-now')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('todo-time-confirm')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('todo-save-button')));
    await tester.pumpAndSettle();
    final repo = Get.find<LocalTodoRepository>();
    expect(repo.items.single.date, isNull);
    expect(repo.items.single.time, matches(RegExp(r'^\d{2}:\d{2}$')));
  });
}
