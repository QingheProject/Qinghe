import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/widgets/brand_mark.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    PackageInfo.setMockInitialValues(
      appName: '青禾',
      packageName: 'dev.qinghe.example',
      version: '2.3.4',
      buildNumber: '12',
      buildSignature: '',
    );
  });
  tearDown(Get.reset);

  testWidgets('关于页展示品牌区和隐私说明', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.about);
    await tester.pumpAndSettle();

    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text('离线大学课表'), findsOneWidget);
    expect(find.text('离线优先'), findsOneWidget);
    expect(find.text('轻量专注'), findsOneWidget);
    expect(find.byKey(const ValueKey('about-privacy-note')), findsOneWidget);
    expect(find.text('2.3.4（构建 12）'), findsOneWidget);
  });

  testWidgets('窄屏大字号下关于页不溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    Get.toNamed<void>(AppRoutes.about);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('about-scroll')), findsOneWidget);
  });
}
