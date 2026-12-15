import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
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

    final added = await repo.add(title: '交作业', date: _today, time: '14:30');
    expect(added, isNotNull);
    await repo.add(title: '复习', date: _today);
    expect(repo.on(_today), hasLength(2));
    expect(
      repo.on(_today).firstWhere((item) => item.time.isNotEmpty).time,
      '14:30',
    );

    final reloaded = LocalTodoRepository();
    await reloaded.load();
    expect(reloaded.items, hasLength(2));
    final id = reloaded.items.first.id;
    await reloaded.toggle(id);
    expect(reloaded.items.firstWhere((item) => item.id == id).done, isTrue);
    await reloaded.remove(id);
    expect(reloaded.items, hasLength(1));
  });

  testWidgets('添加待办后同步显示在周课表和日课表', (tester) async {
    await _bootSchedule(tester);

    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-settings-todos')));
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

    await tester.pageBack();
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

  testWidgets('待办页路由可直接打开', (tester) async {
    await _bootSchedule(tester);
    Get.toNamed<void>(AppRoutes.todos);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('todo-scroll')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-add-button')), findsOneWidget);
  });
}
