import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () =>
        SharedPreferences.setMockInitialValues({'onboarding_completed': true}),
  );
  tearDown(Get.reset);

  testWidgets('外观页分区带说明与选中标记，选项可切换', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.appearance);
    await tester.pumpAndSettle();

    expect(find.text('主题'), findsOneWidget);
    expect(find.text('跟随系统，或固定使用浅色 / 深色'), findsOneWidget);
    expect(find.text('底栏样式'), findsOneWidget);
    expect(find.text('底栏切换动画'), findsOneWidget);
    expect(find.byIcon(AppIcons.check), findsNWidgets(3));

    final darkOption = find.ancestor(
      of: find.text('深色'),
      matching: find.byType(Pressable),
    );
    final pressable = tester.widget<Pressable>(darkOption);
    expect(pressable.pressedColor, isNotNull);
    await tester.tap(darkOption);
    await tester.pump();
    expect(
      Get.find<AppearanceController>().themeMode.value,
      AppearanceThemeMode.dark,
    );
    expect(
      Theme.of(tester.element(find.text('主题'))).brightness,
      Brightness.dark,
    );
    expect(
      identical(
        AppTheme.lightFor(AppAccentTone.qinghe),
        AppTheme.lightFor(AppAccentTone.qinghe),
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
