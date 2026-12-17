import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 以本周周一为第一教学周，保证显示的就是当前周。
final _now = DateTime.now();
final _monday = DateTime(_now.year, _now.month, _now.day - (_now.weekday - 1));

Map<String, Object> _seeded() {
  final config = SemesterConfig(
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
  final import = TimetableImport([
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
  ], config: config);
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

  testWidgets('改完课表外观的尺寸，课表网格立即重绘', (tester) async {
    await _bootSchedule(tester);
    final appearance = Get.find<AppearanceController>();
    final grid = find.byKey(const ValueKey('schedule-grid'));
    final before = tester.getSize(grid).height;

    appearance.previewScheduleRowHeight(68);
    await tester.pump();

    expect(tester.getSize(grid).height, isNot(before));
  });

  testWidgets('在「课表外观」改设置，返回课表页立即生效', (tester) async {
    await _bootSchedule(tester);
    expect(find.text('示例教室'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('schedule-settings-appearance')),
    );
    await tester.pumpAndSettle();

    final locationSwitch = find.byKey(
      const ValueKey('schedule-location-switch'),
    );
    await tester.ensureVisible(locationSwitch);
    await tester.pumpAndSettle();
    await tester.tap(locationSwitch);
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('示例教室'), findsNothing);
  });
}
