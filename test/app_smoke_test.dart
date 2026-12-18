import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/import/jwxt/jwxt_grades.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/import/timetable_import_preview.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/data/repositories/local_academic_repository.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/features/home/widgets/today_lessons.dart';
import 'package:qinghe_app/features/onboarding/controllers/onboarding_controller.dart';
import 'package:qinghe_app/features/profile/views/appearance_page.dart';
import 'package:qinghe_app/features/schedule/widgets/schedule_lesson_card.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';
import 'package:qinghe_app/features/shell/widgets/app_navigation.dart';
import 'package:qinghe_app/features/timetable_setup/views/semester_config_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/timetable_import_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _scrollableIn(String key) => find
    .descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  test('主题配色共用完全中性的背景', () {
    final lightCanvases = {
      for (final tone in AppAccentTone.values) AppColors.lightFor(tone).canvas,
    };
    final darkCanvases = {
      for (final tone in AppAccentTone.values) AppColors.darkFor(tone).canvas,
    };

    expect(lightCanvases, hasLength(1));
    expect(darkCanvases, hasLength(1));
    expect(AppColors.light.canvas, const Color(0xFFF6F6F6));
    expect(AppColors.dark.canvas, const Color(0xFF111111));
  });

  testWidgets('启动页结束后进入引导，逐步前进并进入首页', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    expect(find.text('一眼看完\n整整一周'), findsOneWidget);

    await tester.tap(find.text('继续'));
    await tester.pumpAndSettle();
    expect(Get.find<OnboardingController>().step.value, 1);
    expect(find.text('单双周与调课\n都能说清'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('上一步'));
    await tester.pumpAndSettle();
    expect(Get.find<OnboardingController>().step.value, 0);

    for (var i = 0; i < OnboardingController.stepCount - 1; i++) {
      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('开始使用'));
    await tester.pumpAndSettle();
    expect(find.text('首次设置 · 1 / 3'), findsOneWidget);
    final school = find.byKey(const ValueKey('setup-school'));
    expect(tester.getSize(school).height, greaterThanOrEqualTo(48));
    expect(find.text('选择学校'), findsOneWidget);

    // 学校改为从列表页选择；列表之外的学校可以手动填写。
    await tester.tap(school);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('school-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('school-西南科技大学')), findsOneWidget);
    await tester.tap(find.text('手动填写'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('school-other-field')),
      '示例大学',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('使用该学校'));
    await tester.pumpAndSettle();
    expect(find.text('示例大学'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('setup-nickname')),
      '示例昵称',
    );
    await tester.tap(find.text('继续导入数据'));
    await tester.pumpAndSettle();
    expect(find.text('首次设置 · 2 / 3'), findsOneWidget);
    expect(find.text('示例大学 · 需粘贴 JSON 导入'), findsOneWidget);
    await tester.tap(find.text('稍后导入'));
    await tester.pumpAndSettle();
    final persistedProfile = StudentProfileController();
    await persistedProfile.load();
    expect(persistedProfile.nickname, '示例昵称');

    await tester.drag(
      find.byKey(const ValueKey('home-scroll')),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(find.text('今天没有课程'), findsOneWidget);
    expect(find.text('今日课程'), findsNothing);
    expect(find.text('课程活跃'), findsNothing);
    expect(find.text('快捷入口'), findsNothing);
  });

  testWidgets('小屏手机尺寸下引导各步与首页没有布局溢出', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    for (var i = 0; i < OnboardingController.stepCount; i++) {
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.text(i == OnboardingController.stepCount - 1 ? '开始使用' : '继续'),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('稍后填写'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('稍后导入'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('今天没有课程'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('schedule-grid')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('跳过引导后可以在三个主要页面之间切换', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();

    final shell = Get.find<ShellController>();
    expect(shell.currentIndex.value, 0);

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 1);
    expect(find.byKey(const ValueKey('schedule-grid')), findsOneWidget);

    // 左上角显示周次，右侧是周次切换与设置按钮，课表名称在右下角。
    expect(find.byKey(const ValueKey('schedule-heading')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-week-label')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-week-button')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('schedule-settings-button')),
      findsOneWidget,
    );
    // 标题不再写「课表」，没有导入时退回「我的课表」。
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('schedule-heading'))).data,
      isNot('课表'),
    );

    // 设置页里放课表相关设置与考试信息。
    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(find.text('课表设置'), findsOneWidget);
    expect(find.text('课表外观'), findsOneWidget);
    expect(find.text('导入数据'), findsOneWidget);
    expect(find.text('学期与节次'), findsOneWidget);
    expect(find.text('考试信息'), findsOneWidget);
    await tester.tap(find.text('导入数据'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-jwxt')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-json')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-scan')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // 返回课表设置页，再返回课表。
    expect(find.text('课表设置'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('课表设置'), findsNothing);

    final todayHeader = find.byKey(const ValueKey('schedule-today-header'));
    final headerSize = tester.getSize(todayHeader);
    expect(headerSize.width, headerSize.height);
    final headerDecoration =
        tester.widget<AnimatedContainer>(todayHeader).decoration
            as BoxDecoration;
    expect(
      headerDecoration.color,
      AppColors.light.accent.withValues(alpha: 0.88),
    );
    final todayColumn = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('schedule-today-column')),
    );
    expect(
      (todayColumn.decoration as BoxDecoration).color,
      AppColors.light.accentSoft,
    );

    await tester.tap(find.byKey(const ValueKey('nav-todo')));
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 2);
    expect(find.byKey(const ValueKey('todo-scroll')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 3);
    await tester.tap(find.text('导入数据'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-jwxt')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final about = find.text('关于青禾');
    final scroll = _scrollableIn('profile-scroll');
    await tester.scrollUntilVisible(about, 220, scrollable: scroll);
    final position = tester.state<ScrollableState>(scroll).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    PackageInfo.setMockInitialValues(
      appName: '青禾',
      packageName: 'dev.qinghe.example',
      version: '2.3.4',
      buildNumber: '12',
      buildSignature: '',
    );
    await tester.tap(about);
    await tester.pumpAndSettle();
    expect(find.text('2.3.4（构建 12）'), findsOneWidget);
    expect(find.text('QingheProject/Qinghe'), findsOneWidget);
    expect(find.text('作者'), findsOneWidget);
    expect(find.text('作者 QQ'), findsNothing);
    final qqGroup = find.text('QQ 交流群');
    expect(qqGroup, findsOneWidget);
    expect(find.text('1135791915'), findsOneWidget);
    expect(find.text('赞助 QQ'), findsNothing);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? copiedLink;
    MethodCall? toastFeedback;
    const toastChannel = MethodChannel('dev.qinghe.qinghe_app/toast');
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedLink = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(toastChannel, (call) async {
      toastFeedback = call;
      return null;
    });
    await tester.tap(find.text('GitHub 仓库'));
    await tester.pumpAndSettle();
    expect(copiedLink, 'https://github.com/QingheProject/Qinghe');
    expect(toastFeedback?.method, 'show');
    expect(toastFeedback?.arguments, '已复制 GitHub 仓库链接');
    expect(find.byType(SnackBar), findsNothing);

    const qqChannel = MethodChannel('dev.qinghe.qinghe_app/qq_group');
    MethodCall? groupRequest;
    var qqAvailable = true;
    messenger.setMockMethodCallHandler(qqChannel, (call) async {
      groupRequest = call;
      return qqAvailable;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(qqChannel, null));
    await tester.ensureVisible(qqGroup);
    await tester.tap(qqGroup);
    await tester.pumpAndSettle();
    expect(groupRequest?.method, 'openGroup');
    expect(groupRequest?.arguments, '1135791915');
    expect(copiedLink, 'https://github.com/QingheProject/Qinghe');

    qqAvailable = false;
    await tester.tap(qqGroup);
    await tester.pumpAndSettle();
    expect(copiedLink, '1135791915');
    expect(toastFeedback?.arguments, '已复制群号，可在 QQ 搜索加入');

    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    messenger.setMockMethodCallHandler(toastChannel, null);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-scroll')), findsOneWidget);
  });

  testWidgets('左右滑动不再切换主要页面，只响应导航点击', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();

    final shell = Get.find<ShellController>();
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 0);

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1500);
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 0);

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 1);
  });

  testWidgets('底部导航切换页面直接到位并淡入', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    final shell = Get.find<ShellController>();

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pump();
    expect(shell.currentIndex.value, 1);
    // 不再横向滑动：直接到位，新页面淡入入场。
    expect(shell.pageController.page, 1);
    final fade = find
        .ancestor(
          of: find.byType(PageView),
          matching: find.byType(FadeTransition),
        )
        .first;
    expect(tester.widget<FadeTransition>(fade).opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(shell.pageController.page, 1);
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('兼容旧版贴底样式，连续点击以最后一次选择为准', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'bottom_bar_style': 'fixed',
      'navigation_content_style': 'labels',
    });
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    final bar = find.byType(AppTabBar);
    final scaffold = find.ancestor(of: bar, matching: find.byType(Scaffold));
    expect(tester.widget<Scaffold>(scaffold.first).extendBody, isTrue);
    expect(tester.widget<AppTabBar>(bar).style, BottomBarStyle.fixed);
    expect(
      find.descendant(of: bar, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    expect(find.descendant(of: bar, matching: find.text('首页')), findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.byType(Icon)),
      findsNWidgets(4),
    );

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();

    final shell = Get.find<ShellController>();
    expect(shell.currentIndex.value, 1);
    expect(shell.pageController.page, 1);
    expect(find.byKey(const ValueKey('schedule-grid')), findsOneWidget);
  });

  testWidgets('桌面小组件与通知冷启动或热跳转时读取已保存的课表和配置', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    addTearDown(tester.view.reset);
    final today = DateTime.now();
    const school = '示例学校';
    const semester = '示例学期';
    const course = '外部入口示例课程';
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'appearance_theme': 'dark',
      'appearance_accent_tone': 'ocean',
    });
    await StudentProfileController().save(school: school, nickname: '');
    await LocalTimetableRepository().save(
      TimetableImportPreview(
        base: null,
        config: SemesterConfig(
          name: semester,
          week1Monday: DateTime(
            today.year,
            today.month,
            today.day - (today.weekday - DateTime.monday),
          ),
          weekCount: 1,
          periodStartTimes: const ['08:00'],
          periodDurationMinutes: 45,
        ),
        incoming: [
          TimetableRule(
            id: 'lesson',
            courseId: 'course',
            name: course,
            weekday: today.weekday,
            weeks: const [1],
            startPeriod: 1,
            endPeriod: 1,
          ),
        ],
      ),
    );
    await LocalAcademicRepository().save((
      school: school,
      semester: semester,
      grades: JwxtGrades.parse([
        {'course': course, 'credit': 2, 'point': 3.5},
      ]),
    ));
    const navigation = MethodChannel('dev.qinghe.qinghe_app/navigation');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? pending = 'schedule';
    messenger.setMockMethodCallHandler(navigation, (call) async {
      expect(call.method, 'takePendingSection');
      final target = pending;
      pending = null;
      return target;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(navigation, null));

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    final shell = Get.find<ShellController>();
    expect(shell.currentIndex.value, 1);
    expect(shell.pageController.page, 1);
    expect(find.byKey(const ValueKey('schedule-grid')), findsOneWidget);
    expect(find.text(course), findsOneWidget);
    expect(Get.find<StudentProfileController>().school, school);
    final appearance = Get.find<AppearanceController>();
    expect(appearance.themeMode.value, AppearanceThemeMode.dark);
    expect(appearance.accentTone.value, AppAccentTone.ocean);
    final repository = Get.find<LocalTimetableRepository>();
    final activeTimetable = repository.active;
    expect(activeTimetable?.config.name, semester);

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 3);
    Get.to<void>(() => const AppearancePage());
    await tester.pumpAndSettle();
    expect(find.byType(AppearancePage), findsOneWidget);

    pending = 'schedule';
    await messenger.handlePlatformMessage(
      navigation.name,
      navigation.codec.encodeMethodCall(const MethodCall('openRequested')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 1);
    expect(shell.pageController.page, 1);
    expect(find.byType(AppearancePage), findsNothing);
    expect(find.byKey(const ValueKey('schedule-grid')), findsOneWidget);
    expect(find.text(course), findsOneWidget);

    pending = 'today';
    await messenger.handlePlatformMessage(
      navigation.name,
      navigation.codec.encodeMethodCall(const MethodCall('openRequested')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(shell.currentIndex.value, 0);
    expect(shell.pageController.page, 0);
    expect(
      find.descendant(
        of: find.byType(TodayLessons),
        matching: find.text(course),
      ),
      findsOneWidget,
    );
    expect(find.text('3.50'), findsOneWidget);
    expect(repository.active, same(activeTimetable));
  });

  testWidgets('PageView 挂载前收到的选中项会成为首屏', (tester) async {
    final shell = ShellController();
    await shell.selectSection(1);
    await tester.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: shell.pageController,
          onPageChanged: shell.onPageChanged,
          children: const [Text('首页内容'), Text('课表内容')],
        ),
      ),
    );
    expect(shell.currentIndex.value, 1);
    expect(shell.pageController.page, 1);
    expect(find.text('课表内容'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    shell.onClose();
  });

  testWidgets('我的页面滚动区域延伸到底栏下方，末项仍可滚出底栏', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    final navItem = find.byKey(const ValueKey('nav-profile'));
    await tester.tap(navItem);
    await tester.pumpAndSettle();

    final scrollable = _scrollableIn('profile-scroll');
    final itemBounds = tester.getRect(navItem);
    expect(
      tester.getBottomRight(scrollable).dy,
      greaterThan(itemBounds.bottom),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final last = find.text('关于青禾');
    expect(last.hitTestable(), findsOneWidget);
    expect(tester.getBottomRight(last).dy, lessThan(itemBounds.top));
  });

  testWidgets('教务草稿先预览，确认后课程显示在我的和实际课表', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarding_completed', true);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    final repository = Get.find<LocalTimetableRepository>();

    final today = DateTime.now();
    Get.to<Object?>(
      () => SemesterConfigPage(
        draft: TimetableImport(
          [
            TimetableRule(
              id: 'demo-rule',
              courseId: 'demo-course',
              name: '示例课程甲',
              weekday: 1,
              weeks: const [1],
              startPeriod: 1,
              endPeriod: 2,
            ),
          ],
          config: SemesterConfig(
            name: '导入学期',
            week1Monday: DateTime(
              today.year,
              today.month,
              today.day - today.weekday + DateTime.monday,
            ),
            weekCount: 18,
            periodStartTimes: const ['08:00', '08:55'],
            periodDurationMinutes: 45,
          ),
        ),
        sourceLabel: '教务系统',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('待导入数据'), findsOneWidget);
    expect(find.text('教务系统 · 1 条安排'), findsOneWidget);
    final name = find.byKey(const ValueKey('semester-name'));
    await tester.scrollUntilVisible(
      name,
      220,
      scrollable: _scrollableIn('setup-scroll'),
    );
    await tester.enterText(name, '示例学期');
    final check = find.text('检查并预览');
    expect(check.hitTestable(), findsOneWidget);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(find.text('导入预览'), findsOneWidget);
    expect(repository.active, isNull);
    final commit = find.text('确认导入');
    expect(commit.hitTestable(), findsOneWidget);
    await tester.tap(commit);
    await tester.pumpAndSettle();
    expect(repository.active?.rules.single.name, '示例课程甲');

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    expect(find.text('示例课程甲'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    final dial = find.byKey(const ValueKey('profile-semester-dial'));
    expect(dial, findsOneWidget);
    expect(find.text('示例学期'), findsOneWidget);
    // 进度环里的当前周数字与课程统计同时存在。
    expect(find.textContaining('门课程'), findsOneWidget);
    await tester.tap(dial);
    await tester.pumpAndSettle();
    expect(find.text('示例课程甲'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('课表顶部不响应纵向滚动手势', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();

    final heading = find.byKey(const ValueKey('schedule-heading'));
    final initialTop = tester.getTopLeft(heading).dy;
    await tester.drag(heading, const Offset(0, -180));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(heading).dy, initialTop);

    final grid = find.byKey(const ValueKey('schedule-grid'));
    final initialGridTop = tester.getTopLeft(grid).dy;
    await tester.drag(grid, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(grid).dy, lessThan(initialGridTop));
  });

  testWidgets('窄屏教务导入入口可见，键盘打开后仍能滚动到保存', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarding_completed', true);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.to<void>(() => const TimetableImportPage());
    await tester.pumpAndSettle();

    final jwxt = find.byKey(const ValueKey('import-jwxt'));
    expect(jwxt.hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('import-json')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-scan')), findsOneWidget);

    // 学期与节次已独立成页，配置与保存都在该页完成。
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('semester-name'));
    await tester.ensureVisible(field);
    await tester.enterText(field, '示例学期');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    final save = find.text('保存学期配置');
    await tester.scrollUntilVisible(
      save,
      180,
      scrollable: _scrollableIn('setup-scroll'),
    );
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('外观可切换深浅模式并保留旧配色，使用默认侧滑时长', (tester) async {
    SharedPreferences.setMockInitialValues({
      'appearance_accent_tone': 'violet',
    });
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    final appearanceEntry = find.text('外观');
    await tester.scrollUntilVisible(
      appearanceEntry.hitTestable(),
      220,
      scrollable: _scrollableIn('profile-scroll'),
    );
    expect(find.text('深浅模式与底栏'), findsNothing);
    await tester.tap(appearanceEntry);
    await tester.pumpAndSettle();

    final appearance = Get.find<AppearanceController>();
    final darkOption = find.ancestor(
      of: find.text('深色'),
      matching: find.byType(Pressable),
    );
    final initialBounds = tester.getRect(darkOption);
    await tester.tap(darkOption);
    await tester.pumpAndSettle();
    expect(appearance.themeMode.value, AppearanceThemeMode.dark);
    expect(tester.getRect(darkOption), initialBounds);
    expect(appearance.accentTone.value, AppAccentTone.violet);
    final themeContext = tester.element(find.text('主题'));
    final route = ModalRoute.of(themeContext) as GetPageRoute<void>;
    expect(route.transition, Transition.rightToLeft);
    expect(route.transitionDuration, Get.defaultTransitionDuration);
    expect(route.curve, Get.defaultTransitionCurve);
    final appliedColors = Theme.of(themeContext).extension<AppColors>()!;
    expect(
      appliedColors.accent,
      AppColors.darkFor(AppAccentTone.violet).accent,
    );
    expect(
      appliedColors.canvas,
      AppColors.darkFor(AppAccentTone.violet).canvas,
    );
    expect(appliedColors.canvas, AppColors.dark.canvas);
    expect(find.text('主题配色'), findsNothing);
    expect(find.text('暮紫'), findsNothing);
    expect(find.text('底栏样式'), findsOneWidget);
    expect(find.text('仅文字'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    final todayHeader = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('schedule-today-header')),
    );
    expect(
      (todayHeader.decoration as BoxDecoration).color,
      appliedColors.accent,
    );
  });

  testWidgets('底栏样式和动画实时切换并保存，贴底模式保留系统安全区', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 820)
      ..padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    final tabBar = find.byType(AppTabBar);
    expect(tester.widget<AppTabBar>(tabBar).style, BottomBarStyle.floating);
    expect(tester.widget<AppTabBar>(tabBar).motion, BottomBarMotion.elastic);

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    final appearance = find.text('外观');
    await tester.ensureVisible(appearance);
    await tester.tap(appearance);
    await tester.pumpAndSettle();
    await tester.tap(find.text('贴底'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('标准滑动'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(tester.widget<AppTabBar>(tabBar).style, BottomBarStyle.fixed);
    expect(tester.widget<AppTabBar>(tabBar).motion, BottomBarMotion.standard);
    final surface = tester.getRect(
      find.byKey(const ValueKey('bottom-bar-fixed-surface')),
    );
    expect(surface.left, 0);
    expect(surface.right, 390);
    expect(surface.bottom, 820);
    final schedule = find.byKey(const ValueKey('nav-schedule'));
    expect(tester.getBottomLeft(schedule).dy, lessThanOrEqualTo(820 - 24));

    final restored = AppearanceController();
    await restored.load();
    expect(restored.bottomBarStyle.value, BottomBarStyle.fixed);
    expect(restored.bottomBarMotion.value, BottomBarMotion.standard);

    tester.view.physicalSize = const Size(1024, 820);
    await tester.pumpAndSettle();
    expect(tabBar, findsNothing);
    expect(find.byType(AppSideRail), findsOneWidget);
  });

  testWidgets('窄屏大字号下日期保持方形，主题选项可以重新排布', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    tester.view
      ..physicalSize = const Size(320, 740)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    final today = tester.getSize(
      find.byKey(const ValueKey('schedule-today-header')),
    );
    expect(today.width, today.height);
    expect(tester.takeException(), isNull);

    Get.to<void>(() => const AppearancePage());
    await tester.pumpAndSettle();
    final system = find.text('跟随系统');
    final dark = find.text('深色');
    expect(
      tester.getTopLeft(dark).dy,
      greaterThan(tester.getTopLeft(system).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('课表外观设置会实时更新模拟预览', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();

    // 课表设置挪到了课表页顶部。
    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('schedule-settings-appearance')),
    );
    await tester.pumpAndSettle();

    final appearance = Get.find<AppearanceController>();
    final previewCard = find.byKey(
      const ValueKey('schedule-preview-course-card'),
    );
    final initialHeight = tester.getSize(previewCard).height;

    final paletteDrawer = find.byKey(const ValueKey('course-palette-drawer'));
    await tester.ensureVisible(paletteDrawer);
    await tester.tap(paletteDrawer);
    await tester.pumpAndSettle();
    expect(find.text('选择一套课程颜色'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('course-palette-monochrome')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('course-palette-ocean')));
    await tester.pumpAndSettle();
    expect(appearance.courseColorScheme.value, CourseColorScheme.ocean);

    final centeredTextLayout = find.byKey(
      const ValueKey('schedule-text-layout-center'),
    );
    await tester.ensureVisible(centeredTextLayout);
    await tester.pumpAndSettle();
    await tester.tap(centeredTextLayout);
    await tester.pumpAndSettle();
    expect(appearance.scheduleTextLayout.value, ScheduleTextLayout.center);

    final topTimeAlignment = find.byKey(
      const ValueKey('schedule-time-alignment-top'),
    );
    await tester.ensureVisible(topTimeAlignment);
    await tester.tap(topTimeAlignment);
    await tester.pumpAndSettle();
    expect(appearance.scheduleTimeAlignment.value, ScheduleTimeAlignment.top);

    final sideBySideRail = find.byKey(
      const ValueKey('schedule-rail-layout-sideBySide'),
    );
    await tester.ensureVisible(sideBySideRail);
    await tester.pumpAndSettle();
    await tester.tap(sideBySideRail);
    await tester.pumpAndSettle();
    expect(
      appearance.scheduleRailTextLayout.value,
      ScheduleRailTextLayout.sideBySide,
    );
    expect(tester.takeException(), isNull);

    final timeEditor = find.byKey(const ValueKey('schedule-time-editor'));
    await tester.ensureVisible(timeEditor);
    await tester.tap(timeEditor);
    await tester.pumpAndSettle();
    final durationSlider = find.byKey(
      const ValueKey('schedule-duration-slider'),
    );
    await tester.drag(durationSlider, const Offset(60, 0));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('schedule-time-0')),
      '08:15',
    );
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(appearance.scheduleStartTimes.first, '08:15');
    expect(appearance.schedulePeriodDuration.value, greaterThan(45));
    await tester.ensureVisible(
      find.byKey(const ValueKey('schedule-appearance-preview')),
    );
    await tester.pumpAndSettle();
    expect(find.text('08:15'), findsOneWidget);
    expect(
      find.text(
        calculateScheduleEndTime(
          '08:15',
          appearance.schedulePeriodDuration.value.round(),
        ),
      ),
      findsOneWidget,
    );

    final heightSlider = find.descendant(
      of: find.byKey(const ValueKey('schedule-height-slider')),
      matching: find.byType(Slider),
    );
    await tester.ensureVisible(heightSlider);
    await tester.pumpAndSettle();
    await tester.drag(heightSlider, const Offset(140, 0));
    await tester.pumpAndSettle();
    expect(appearance.scheduleRowHeight.value, greaterThan(52));
    expect(tester.getSize(previewCard).height, greaterThan(initialHeight));

    final widthSetting = find.byKey(const ValueKey('schedule-width-slider'));
    await tester.ensureVisible(widthSetting);
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(of: widthSetting, matching: find.byType(Slider)),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();
    expect(appearance.scheduleCardWidth.value, lessThan(1));

    final verticalInsetSetting = find.byKey(
      const ValueKey('schedule-vertical-inset-slider'),
    );
    await tester.ensureVisible(verticalInsetSetting);
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(of: verticalInsetSetting, matching: find.byType(Slider)),
      const Offset(100, 0),
    );
    await tester.pumpAndSettle();
    expect(appearance.scheduleVerticalInset.value, greaterThan(2));

    final opacitySetting = find.byKey(
      const ValueKey('schedule-opacity-slider'),
    );
    await tester.ensureVisible(opacitySetting);
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(of: opacitySetting, matching: find.byType(Slider)),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();
    expect(appearance.scheduleCardOpacity.value, lessThan(1));

    final saturationSetting = find.byKey(
      const ValueKey('schedule-saturation-slider'),
    );
    await tester.ensureVisible(saturationSetting);
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(of: saturationSetting, matching: find.byType(Slider)),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();
    expect(appearance.scheduleCourseSaturation.value, lessThan(1));

    final radiusSetting = find.byKey(const ValueKey('schedule-radius-slider'));
    await tester.ensureVisible(radiusSetting);
    await tester.pumpAndSettle();
    final radiusSlider = find.descendant(
      of: radiusSetting,
      matching: find.byType(Slider),
    );
    await tester.drag(radiusSlider, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(appearance.scheduleCardRadius.value, greaterThan(10));
    expect(
      tester.widget<ScheduleLessonCard>(previewCard).cornerRadius,
      appearance.scheduleCardRadius.value,
    );

    final sliderBounds = tester.getRect(radiusSlider);
    expect(sliderBounds.height, greaterThanOrEqualTo(48));
    final sliderColors = tester.element(radiusSlider).colors;
    final rail = Rect.fromLTWH(
      8,
      (sliderBounds.height - 32) / 2,
      sliderBounds.width - 16,
      32,
    );
    for (final value in [0.0, 20.0]) {
      final thumbX = value == 0 ? 24.0 : sliderBounds.width - 24;
      await tester.tapAt(
        Offset(sliderBounds.left + thumbX, sliderBounds.center.dy),
      );
      await tester.pumpAndSettle();
      expect(appearance.scheduleCardRadius.value, value);
      final fill = Rect.fromLTRB(rail.left, rail.top, thumbX + 16, rail.bottom);
      final expectedPaint = paints
        ..rrect(rrect: RRect.fromRectAndRadius(rail, const Radius.circular(16)))
        ..rrect(
          rrect: RRect.fromRectAndRadius(fill, const Radius.circular(16)),
          color: sliderColors.accent,
        );
      for (var step = 0; step <= 10; step++) {
        expectedPaint.circle(
          x: 24 + (sliderBounds.width - 48) * step / 10,
          radius: 2.5,
        );
      }
      expect(
        radiusSlider,
        expectedPaint
          ..circle(x: thumbX, radius: 11, color: sliderColors.onAccent),
      );
    }

    final borderSwitch = find.byKey(const ValueKey('schedule-border-switch'));
    await tester.ensureVisible(borderSwitch);
    await tester.pumpAndSettle();
    await tester.tap(borderSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowBorder.value, isTrue);

    final borderWidthSetting = find.byKey(
      const ValueKey('schedule-border-width-slider'),
    );
    await tester.ensureVisible(borderWidthSetting);
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(of: borderWidthSetting, matching: find.byType(Slider)),
      const Offset(120, 0),
    );
    await tester.pumpAndSettle();
    expect(appearance.scheduleBorderWidth.value, greaterThan(1));

    final topLineSwitch = find.byKey(
      const ValueKey('schedule-top-line-switch'),
    );
    await tester.ensureVisible(topLineSwitch);
    await tester.pumpAndSettle();
    await tester.tap(topLineSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowTopLine.value, isFalse);

    final gridLinesSwitch = find.byKey(
      const ValueKey('schedule-grid-lines-switch'),
    );
    await tester.ensureVisible(gridLinesSwitch);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('schedule-preview-grid-line-1')),
      findsOneWidget,
    );
    await tester.tap(gridLinesSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowGridLines.value, isFalse);
    expect(
      find.byKey(const ValueKey('schedule-preview-grid-line-1')),
      findsNothing,
    );

    final timeSwitch = find.byKey(const ValueKey('schedule-time-switch'));
    await tester.ensureVisible(timeSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowTime.value, isTrue);
    await tester.tap(timeSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowTime.value, isFalse);

    final currentTimeLineSwitch = find.byKey(
      const ValueKey('schedule-current-time-line-switch'),
    );
    await tester.ensureVisible(currentTimeLineSwitch);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('schedule-preview-current-time-line')),
      findsOneWidget,
    );
    await tester.tap(currentTimeLineSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowCurrentTimeLine.value, isFalse);
    expect(
      find.byKey(const ValueKey('schedule-preview-current-time-line')),
      findsNothing,
    );

    final weekendSwitch = find.byKey(const ValueKey('schedule-weekend-switch'));
    await tester.ensureVisible(weekendSwitch);
    await tester.pumpAndSettle();
    expect(find.text('周六'), findsOneWidget);
    await tester.tap(weekendSwitch);
    await tester.pumpAndSettle();
    expect(appearance.scheduleShowWeekend.value, isFalse);
    expect(find.text('周六'), findsNothing);

    expect(find.byKey(const ValueKey('schedule-appearance-preview')), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('导入数据页可用粘贴 JSON 读取课表', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarding_completed', true);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    Get.to<void>(() => const TimetableImportPage());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-pick-school')), findsNothing);
    // 导入入口的按压反馈与其他列表行一致。
    for (final key in ['import-jwxt', 'import-json', 'import-scan']) {
      final pressable = tester.widget<Pressable>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Pressable),
        ),
      );
      expect(pressable.pressedColor, isNotNull);
    }
    await tester.tap(find.byKey(const ValueKey('import-json')));
    await tester.pumpAndSettle();
    expect(find.text('粘贴 JSON'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('json-insert-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('json-import-submit')));
    await tester.pumpAndSettle();
    expect(find.text('JSON · 已读取 1 条安排'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
