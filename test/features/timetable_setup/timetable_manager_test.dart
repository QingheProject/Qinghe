import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/data/import/timetable_import_preview.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

TimetableImportPreview _preview(String name) => TimetableImportPreview(
  base: null,
  config: SemesterConfig(
    name: name,
    week1Monday: DateTime(2026, 9, 7),
    weekCount: 18,
    periodStartTimes: const ['08:00', '08:55'],
    periodDurationMinutes: 45,
  ),
  incoming: [
    TimetableRule(
      id: '$name-R1',
      courseId: '$name-C1',
      name: '示例课程',
      weekday: 1,
      weeks: const [1],
      startPeriod: 1,
      endPeriod: 2,
    ),
  ],
);

void main() {
  tearDown(Get.reset);

  test('多课表可切换、重命名与删除，删除当前课表后自动切换', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalTimetableRepository();
    await repo.load();
    await repo.save(_preview('第一学期'));
    await repo.save(_preview('第二学期'));
    expect(repo.timetables, hasLength(2));
    final first = repo.timetables.first;
    final second = repo.timetables.last;
    expect(repo.active?.id, second.id);

    await repo.setActive(first.id);
    expect(repo.active?.id, first.id);

    await repo.rename(first.id, '改名后的学期');
    expect(repo.find(first.id)!.config.name, '改名后的学期');
    expect(repo.active?.id, first.id);

    await repo.remove(first.id);
    expect(repo.timetables.single.id, second.id);
    expect(repo.active?.id, second.id);

    await repo.remove(second.id);
    expect(repo.timetables, isEmpty);
    expect(repo.active, isNull);

    final reloaded = LocalTimetableRepository();
    await reloaded.load();
    expect(reloaded.timetables, isEmpty);
    expect(reloaded.readFailed, isFalse);
  });

  testWidgets('课表管理页可切换、重命名、删除并新建课表', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final seeded = LocalTimetableRepository();
    await seeded.save(_preview('第一学期'));
    await seeded.save(_preview('第二学期'));

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('schedule-settings-timetables')),
    );
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTimetableRepository>();
    final first = repo.timetables.first;
    final second = repo.timetables.last;
    expect(find.text('第一学期'), findsOneWidget);
    expect(find.text('第二学期'), findsOneWidget);
    expect(find.text('当前'), findsOneWidget);
    expect(repo.active?.id, second.id);

    // 点击另一份课表即可切换当前使用。
    await tester.tap(find.byKey(ValueKey('timetable-row-${first.id}')));
    await tester.pumpAndSettle();
    expect(repo.active?.id, first.id);

    // 重命名当前课表。
    await tester.tap(find.byKey(ValueKey('timetable-more-${first.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timetable-action-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('timetable-rename-field')),
      '改名后的学期',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(repo.find(first.id)!.config.name, '改名后的学期');
    expect(find.text('改名后的学期'), findsOneWidget);

    // 删除当前课表后自动切到剩下的一份。
    await tester.tap(find.byKey(ValueKey('timetable-more-${first.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timetable-action-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timetable-delete-confirm')));
    await tester.pumpAndSettle();
    expect(repo.timetables.single.id, second.id);
    expect(repo.active?.id, second.id);
    expect(find.text('改名后的学期'), findsNothing);

    // 新建课表进入学期配置页，不沿用当前课表的「目标学期」下拉。
    await tester.tap(find.byKey(const ValueKey('timetable-new-button')));
    await tester.pumpAndSettle();
    expect(find.text('目标学期'), findsNothing);
    expect(find.text('保存学期配置'), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.semesterConfig);
  });

  testWidgets('课表顶部的课表胶囊可以直接切换课表', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final seeded = LocalTimetableRepository();
    await seeded.save(_preview('第一学期'));
    await seeded.save(_preview('第二学期'));

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();

    final repo = Get.find<LocalTimetableRepository>();
    final first = repo.timetables.first;
    expect(repo.active?.id, repo.timetables.last.id);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('schedule-heading'))).data,
      '第二学期',
    );

    // 点开顶部的课表胶囊，选另一份课表即可切换。
    await tester.tap(find.byKey(const ValueKey('schedule-timetable-switch')));
    await tester.pumpAndSettle();
    expect(find.text('切换课表'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('switch-timetable-${first.id}')));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(repo.active?.id, first.id);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('schedule-heading'))).data,
      '第一学期',
    );
    // 等切换提示消失，免得盖住下一次弹出的抽屉。
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // 抽屉底部还能进课表管理页。
    await tester.tap(find.byKey(const ValueKey('schedule-timetable-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('switch-timetable-manage')));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.timetables);
  });
}
