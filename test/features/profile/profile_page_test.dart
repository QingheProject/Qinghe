import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'student_profile_v1': ['西南科技大学', '小禾', '2024级'],
      'student_profile_avatar_v1': ['3', '4'],
      'student_profile_background_v1': 1,
    }),
  );
  tearDown(Get.reset);

  testWidgets('我的页展示头像、背景图、个人资料、学校和年级，并可修改', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-card')), findsOneWidget);
    expect(find.byType(StudentAvatar), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.contains('profile_cover_'),
      ),
      findsOneWidget,
    );
    expect(find.text('小禾'), findsOneWidget);
    expect(find.text('西南科技大学'), findsOneWidget);
    expect(find.text('2024级'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-card')));
    await tester.pumpAndSettle();
    expect(find.text('编辑个人信息'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('profile-name-field')),
      '小满',
    );
    final gradeField = find.byKey(const ValueKey('profile-grade-field'));
    await tester.ensureVisible(gradeField);
    await tester.pumpAndSettle();
    await tester.enterText(gradeField, '2025级');
    final iconChoice = find.byKey(const ValueKey('profile-avatar-icon-5'));
    await tester.ensureVisible(iconChoice);
    await tester.pumpAndSettle();
    await tester.tap(iconChoice);
    final backgroundChoice = find.byKey(const ValueKey('profile-background-2'));
    await tester.ensureVisible(backgroundChoice);
    await tester.pumpAndSettle();
    await tester.tap(backgroundChoice);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();

    expect(find.text('小满'), findsOneWidget);
    expect(find.text('2025级'), findsOneWidget);
    final profile = Get.find<StudentProfileController>();
    expect(profile.nickname, '小满');
    expect(profile.grade, '2025级');
    expect(profile.avatarIcon, 5);
    expect(profile.backgroundIndex, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('我的页可以显示图库头像与背景，编辑面板提供图库入口', (tester) async {
    final imagePath = File(
      'assets/images/profile_cover_dawn.png',
    ).absolute.path;
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'student_profile_v1': ['西南科技大学', '小禾', '2024级'],
      'student_profile_avatar_image_v1': imagePath,
      'student_profile_background_image_v1': imagePath,
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is FileImage,
      ),
      findsNWidgets(2),
    );
    await tester.tap(find.byKey(const ValueKey('profile-card')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-avatar-gallery')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-background-gallery')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
