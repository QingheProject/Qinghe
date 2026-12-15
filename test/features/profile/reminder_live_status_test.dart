import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/reminder_controller.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () =>
        SharedPreferences.setMockInitialValues({'onboarding_completed': true}),
  );
  tearDown(Get.reset);

  testWidgets('宽窗口中的提醒设置与页面内容区对齐', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.reminders);
    await tester.pumpAndSettle();

    final scroll = tester.getRect(
      find.byKey(const ValueKey('reminder-settings-scroll')),
    );
    final card = tester.getRect(
      find.byKey(const ValueKey('reminder-class-card')),
    );
    expect(scroll.width, 640);
    expect(scroll.center.dx, 640);
    expect(card.left - scroll.left, 20);
    expect(scroll.right - card.right, 20);
  });

  testWidgets('提醒设置页说明实时通知的展示方式与焦点通知状态', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.reminders);
    await tester.pumpAndSettle();

    final switchContext = tester.element(
      find.byKey(const ValueKey('上课提醒-switch')),
    );
    final palette = switchContext.colors;
    final theme = SwitchTheme.of(switchContext);
    expect(theme.trackColor?.resolve({WidgetState.selected}), palette.accent);
    expect(theme.trackColor?.resolve({}), palette.surfaceMuted);
    expect(theme.thumbColor?.resolve({WidgetState.selected}), palette.onAccent);
    expect(theme.trackOutlineColor?.resolve({}), palette.line);

    final card = find.byKey(const ValueKey('reminder-live-status'));
    await tester.scrollUntilVisible(
      card,
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('reminder-settings-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(card, findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-preview-live')), findsNothing);
    expect(
      find.descendant(of: card, matching: find.text('上课中的实时通知')),
      findsOneWidget,
    );
    // 测试环境没有原生通道，按「不支持实时通知」展示。
    expect(
      find.descendant(of: card, matching: find.text('不支持实时通知')),
      findsOneWidget,
    );
  });

  testWidgets('截止时间步进与单位切换可用', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-reminder')));
    await tester.pumpAndSettle();

    final settings = Get.find<ReminderController>();
    final field = find.byKey(const ValueKey('上课提醒-minutes'));
    expect(tester.widget<TextField>(field).controller!.text, '15');

    await tester.tap(find.byKey(const ValueKey('上课提醒-plus')));
    await tester.pumpAndSettle();
    expect(settings.classLeadMinutes.value, 16);

    await tester.tap(find.byKey(const ValueKey('上课提醒-minus')));
    await tester.pumpAndSettle();
    expect(settings.classLeadMinutes.value, 15);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('reminder-class-card')),
        matching: find.text('小时'),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '1');
    await tester.tap(find.byKey(const ValueKey('上课提醒-save')));
    await tester.pumpAndSettle();
    expect(settings.classLeadMinutes.value, 60);
  });

  testWidgets('窄屏大字号下课程提醒布局不溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.reminders);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('上课提醒-switch')), findsOneWidget);
  });
}
