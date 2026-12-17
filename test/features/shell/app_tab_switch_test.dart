import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();
final _monday = DateTime(_now.year, _now.month, _now.day - (_now.weekday - 1));

Map<String, Object> _seeded() {
  final config = SemesterConfig(
    name: '示例学期',
    week1Monday: _monday,
    weekCount: 18,
    periodStartTimes: const ['08:00', '08:55', '10:00', '10:55'],
    periodDurationMinutes: 45,
  );
  final import = TimetableImport([
    TimetableRule(
      id: 'R1',
      courseId: 'C1',
      name: '示例课程甲',
      weekday: 1,
      weeks: const [1, 2, 3],
      startPeriod: 1,
      endPeriod: 2,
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

void main() {
  tearDown(Get.reset);

  testWidgets('从首页切到我的页不再把课表、待办页一起构建出来', (tester) async {
    SharedPreferences.setMockInitialValues(_seeded());
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(PageView),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    // 跨页切换改为淡入，此时还在动画中。
    expect(fade.opacity.value, lessThan(1));

    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('示例课程甲'), findsNothing);
      expect(find.byKey(const ValueKey('todo-page-title')), findsNothing);
    }
    await tester.pumpAndSettle();

    final shell = Get.find<ShellController>();
    expect(shell.currentIndex.value, 3);
    expect(shell.pageController.page, 3);
    expect(find.byKey(const ValueKey('profile-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('切到课表也直接到位并淡入，不横向滑动', (tester) async {
    SharedPreferences.setMockInitialValues(_seeded());
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pump();

    final shell = Get.find<ShellController>();
    expect(shell.currentIndex.value, 1);
    expect(shell.pageController.page, 1);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(PageView),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, lessThan(1));
    expect(find.byKey(const ValueKey('todo-page-title')), findsNothing);

    await tester.pumpAndSettle();
    expect(fade.opacity.value, 1);
    expect(find.text('示例课程甲'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
