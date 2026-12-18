import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/app/widgets/app_academic_summary.dart';
import 'package:qinghe_app/app/widgets/app_detail_dialog.dart';
import 'package:qinghe_app/app/widgets/brand_mark.dart';
import 'package:qinghe_app/app/widgets/reveal.dart';
import 'package:qinghe_app/data/import/jwxt/jwxt_grades.dart';
import 'package:qinghe_app/data/import/timetable_import_preview.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/data/repositories/local_academic_repository.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/data/repositories/sample_timetable_repository.dart';
import 'package:qinghe_app/data/sources/swust_source.dart';
import 'package:qinghe_app/features/home/controllers/home_controller.dart';
import 'package:qinghe_app/features/home/views/home_page.dart';
import 'package:qinghe_app/features/home/widgets/course_activity_heatmap.dart';
import 'package:qinghe_app/features/home/widgets/today_lessons.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';
import 'package:qinghe_app/features/splash/views/splash_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('课表动画只在启动页播放，进入和返回首页直接展示内容', (tester) async {
    addTearDown(Get.reset);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'schedule_show_course_rhythm': true,
    });
    await tester.pumpWidget(const QingheApp());
    expect(
      find.descendant(
        of: find.byType(SplashPage),
        matching: find.byType(BrandMark),
      ),
      findsOneWidget,
    );

    final home = find.byType(HomePage);
    for (var frame = 0; frame < 40 && home.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    void expectHomeContent() {
      expect(home, findsOneWidget);
      expect(find.byType(CourseActivityHeatmap), findsOneWidget);
      expect(
        find.descendant(of: home, matching: find.byType(BrandMark)),
        findsNothing,
      );
      expect(
        find.descendant(of: home, matching: find.byType(Reveal)),
        findsNothing,
      );
    }

    expectHomeContent();
    await tester.pumpAndSettle();

    final shell = Get.find<ShellController>();
    await shell.selectSection(3, animate: false);
    await tester.pump();
    await shell.selectSection(0, animate: false);
    await tester.pump();
    expectHomeContent();

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('课程节奏默认关闭，在设置的外观里打开后首页才显示', (tester) async {
    addTearDown(Get.reset);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    expect(find.text('课程节奏'), findsNothing);
    expect(find.byType(CourseActivityHeatmap), findsNothing);

    Get.toNamed<void>(AppRoutes.appearance);
    await tester.pumpAndSettle();
    final rhythmSwitch = find.byKey(
      const ValueKey('appearance-course-rhythm-switch'),
    );
    await tester.dragUntilVisible(
      rhythmSwitch,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(rhythmSwitch);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('课程节奏'), findsOneWidget);
    expect(find.byType(CourseActivityHeatmap), findsOneWidget);
  });

  testWidgets('首页按时间展示当天课程和考试，考试独占一天时也会出现', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(940, 900);
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);
    SharedPreferences.setMockInitialValues({});
    Get.put(StudentProfileController());
    Get.put(LocalAcademicRepository());
    var now = DateTime(2026, 11, 20, 7);
    final table = LocalTimetableRepository();
    await table.save(
      TimetableImportPreview(
        base: null,
        config: SemesterConfig(
          name: '示例学期',
          week1Monday: DateTime(2026, 11, 16),
          weekCount: 1,
          periodStartTimes: ['08:00', '14:00'],
          periodDurationMinutes: 45,
        ),
        incoming: [
          for (final period in [1, 2])
            TimetableRule(
              id: 'rule-$period',
              courseId: 'course-$period',
              name: '示例课程 $period',
              weekday: DateTime.friday,
              weeks: const [1],
              startPeriod: period,
              endPeriod: period,
            ),
        ],
      ),
      exams: [
        TimetableExam(
          id: 'morning',
          courseName: '示例考试甲',
          date: now,
          startMinute: 630,
          endMinute: 705,
          location: '示例考场',
          seat: '12',
        ),
        TimetableExam(
          id: 'no-time',
          courseName: '示例考试乙',
          date: DateTime(2026, 11, 30),
        ),
      ],
    );
    final controller = Get.put(HomeController(table, clock: () => now));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    final exam = find.byKey(const ValueKey('today-exam-morning'));
    final y = tester.getTopLeft(exam).dy;
    expect(y, greaterThan(tester.getTopLeft(find.text('示例课程 1')).dy));
    expect(y, lessThan(tester.getTopLeft(find.text('示例课程 2')).dy));
    expect(find.text('10:30'), findsOneWidget);
    expect(find.text('11:45'), findsOneWidget);
    expect(find.text('示例考场 · 座位 12'), findsOneWidget);
    expect(find.text('考试 · 示例考试乙'), findsNothing);

    await tester.tap(exam);
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppDetailDialog>(find.byType(AppDetailDialog)).label,
      '考试详情',
    );
    expect(find.text('10:30–11:45'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    now = DateTime(2026, 11, 30);
    controller.refreshClock();
    await tester.pumpAndSettle();
    expect(find.text('考试 · 示例考试乙'), findsOneWidget);
    expect(find.text('时间待定'), findsOneWidget);
    expect(find.text('今天没有课程'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('首页依次展示热力表、绩点学分和可打开详情的课程卡', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 1000);
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);
    SharedPreferences.setMockInitialValues({});
    final profile = Get.put(StudentProfileController());
    await profile.save(school: swustSource.school, nickname: '');
    Get.put(AppearanceController()).scheduleShowCourseRhythm.value = true;
    final academics = Get.put(LocalAcademicRepository());
    Get.put(
      HomeController(
        SampleTimetableRepository(),
        clock: () => DateTime(2026, 11, 20, 10, 10),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    final agenda = find.byType(TodayLessons);
    final chart = find.byType(CourseActivityHeatmap);
    final summary = find.byType(AppAcademicSummary);
    Finder course(String name) =>
        find.descendant(of: agenda, matching: find.text(name));
    void expectSectionOrder() {
      expect(
        tester.getBottomLeft(chart).dy,
        lessThan(tester.getTopLeft(summary).dy),
      );
      expect(
        tester.getBottomLeft(summary).dy,
        lessThan(tester.getTopLeft(agenda).dy),
      );
    }

    expectSectionOrder();
    final cells = find.descendant(
      of: chart,
      matching: find.byType(AspectRatio),
    );
    expect(cells, findsNWidgets(28));
    expect(tester.getSize(cells.first).aspectRatio, closeTo(1, 0.001));
    final firstCell = tester.widget<DecoratedBox>(
      find.descendant(of: cells.first, matching: find.byType(DecoratedBox)),
    );
    expect(
      (firstCell.decoration as BoxDecoration).color,
      const Color(0xFF77BD91),
    );
    expect(
      find.descendant(
        of: cells,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text && RegExp(r'\d').hasMatch(widget.data ?? ''),
        ),
      ),
      findsNothing,
    );
    void expectWeekDates() {
      const mondays = ['10月26日', '11月2日', '11月9日', '11月16日'];
      final mondayHeader = find.descendant(of: chart, matching: find.text('一'));
      for (final (row, date) in mondays.indexed) {
        final label = find.text(date);
        final mondayCell = cells.at(row * DateTime.daysPerWeek);
        expect(label, findsOneWidget);
        expect(
          tester.getCenter(label).dy,
          closeTo(tester.getCenter(mondayCell).dy, 0.01),
        );
        expect(
          tester.getCenter(mondayCell).dx,
          closeTo(tester.getCenter(mondayHeader).dx, 0.01),
        );
      }
    }

    expectWeekDates();
    expect(find.bySemanticsLabel('2026年10月26日，星期一'), findsOneWidget);
    final today = find.bySemanticsLabel('今天，11月20日，2 次课');
    expect(today, findsOneWidget);
    final todayBoxes = find.descendant(
      of: today,
      matching: find.byType(DecoratedBox),
    );
    expect(todayBoxes, findsNWidgets(2));
    final outline =
        tester.widget<DecoratedBox>(todayBoxes.first).decoration
            as BoxDecoration;
    final swatch =
        tester.widget<DecoratedBox>(todayBoxes.last).decoration
            as BoxDecoration;
    final border = (outline.border! as Border).top;
    expect(border.color.computeLuminance(), greaterThan(0.5));
    expect(swatch.color, const Color(0xFF77BD91));
    expect(
      tester.getRect(todayBoxes.last).left -
          tester.getRect(todayBoxes.first).left,
      greaterThan(border.width),
    );
    semantics.dispose();
    await tester.tap(cells.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final bubble = find.text('课程: 2');
    final fade = find.ancestor(
      of: bubble,
      matching: find.byType(FadeTransition),
    );
    double bubbleOpacity() =>
        tester.widget<FadeTransition>(fade.first).opacity.value;
    expect(
      tester.getBottomLeft(bubble).dy,
      lessThan(tester.getTopLeft(cells.first).dy),
    );
    expect(bubbleOpacity(), allOf(greaterThan(0), lessThan(1)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(bubbleOpacity(), 1);
    Tooltip.dismissAllToolTips();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 25));
    expect(bubbleOpacity(), allOf(greaterThan(0), lessThan(1)));
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);
    expect(
      tester.getTopLeft(course('示例课程甲')).dy,
      greaterThan(tester.getTopLeft(course('示例课程戊')).dy),
    );
    final timelineCards = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key as ValueKey<String>).value.startsWith('today-lesson-'),
    );
    expect(timelineCards, findsNWidgets(2));
    expect(
      tester.getTopLeft(timelineCards.last).dy -
          tester.getBottomLeft(timelineCards.first).dy,
      greaterThanOrEqualTo(12),
    );
    expect(find.text('未获取到成绩与绩点'), findsOneWidget);

    await academics.save((
      school: swustSource.school,
      semester: '示例学期',
      grades: JwxtGrades.parse([
        {'course': '示例课程', 'credit': 2, 'point': 3.5, 'courseType': '必修'},
      ]),
    ));
    await tester.pumpAndSettle();
    expect(find.text('未获取到成绩与绩点'), findsNothing);
    expect(find.text('3.50'), findsOneWidget);
    expect(find.text('/ 5'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('必修'), findsNothing);
    expect(
      tester.getTopLeft(find.text('绩点')).dy,
      tester.getTopLeft(find.text('学分')).dy,
    );
    expect(find.byTooltip('查看课表'), findsNothing);
    expect(find.byTooltip('成绩与学分详情'), findsNothing);

    await tester.tap(course('示例课程甲'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppDetailDialog>(find.byType(AppDetailDialog)).title,
      '示例课程甲',
    );
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('绩点'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final gradesTitle = find.text('个人成绩');
    final entryX = tester.getCenter(gradesTitle).dx;
    final route = ModalRoute.of(tester.element(gradesTitle))!;
    expect(route.transitionDuration, Get.defaultTransitionDuration);
    await tester.pumpAndSettle();
    expect(entryX, greaterThan(tester.getCenter(gradesTitle).dx));
    expect(find.text('示例课程'), findsOneWidget);
    expect(gradesTitle, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expectSectionOrder();
    expectWeekDates();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
