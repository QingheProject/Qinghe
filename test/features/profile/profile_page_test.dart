import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Color> pixelAt(
  WidgetTester tester,
  GlobalKey boundaryKey,
  Offset point,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final offset = (point.dy.floor() * image.width + point.dx.floor()) * 4;
    final color = Color.fromARGB(
      bytes.getUint8(offset + 3),
      bytes.getUint8(offset),
      bytes.getUint8(offset + 1),
      bytes.getUint8(offset + 2),
    );
    image.dispose();
    return color;
  }))!;
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'student_profile_v1': ['西南科技大学', '小禾', '大二', '软件工程'],
      'student_profile_background_v1': 1,
    }),
  );
  tearDown(Get.reset);

  testWidgets('我的页展示圆形头像、背景图、个人资料和学校、年级、专业，并可修改', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-edit-button')), findsOneWidget);
    expect(find.byType(StudentAvatar), findsOneWidget);
    final avatarBox = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(StudentAvatar),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      (avatarBox.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(36),
    );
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
    expect(find.text('大二 · 软件工程'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-card')));
    await tester.pumpAndSettle();
    expect(find.text('编辑个人信息'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('profile-name-field')),
      '小满',
    );
    await tester.tap(find.byKey(const ValueKey('profile-grade-field')));
    await tester.pumpAndSettle();
    expect(find.text('选择年级'), findsOneWidget);
    expect(find.text('大五'), findsOneWidget);
    expect(find.text('研三'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-grade-option-大三')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('profile-major-field')));
    await tester.pumpAndSettle();
    expect(find.text('选择专业'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-major-scroll')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('profile-major-scroll')),
        matching: find.byType(Divider),
      ),
      findsNothing,
    );
    final search = find.byKey(const ValueKey('major-search-field'));
    expect(
      tester
          .widget<Pressable>(
            find.descendant(
              of: find.byKey(const ValueKey('profile-major-option-城乡规划')),
              matching: find.byType(Pressable),
            ),
          )
          .pressedColor,
      isNotNull,
    );
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('profile-major-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final listRect = tester.getRect(
      find.byKey(const ValueKey('profile-major-scroll')),
    );
    final firstLetter = tester.getCenter(
      find.byKey(const ValueKey('profile-major-letter-C')),
    );
    final lastLetter = tester.getCenter(
      find.byKey(const ValueKey('profile-major-letter-Z')),
    );
    expect(
      (firstLetter.dy + lastLetter.dy) / 2,
      closeTo(listRect.center.dy, 1),
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('profile-major-letter-Z')))
          .height,
      lessThanOrEqualTo(20),
    );
    final beforeJump = tester.state<ScrollableState>(list).position.pixels;
    await tester.tap(find.byKey(const ValueKey('profile-major-letter-Z')));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(list).position.pixels,
      greaterThan(beforeJump),
    );
    final afterJump = tester.state<ScrollableState>(list).position.pixels;
    final drag = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('profile-major-letter-Z'))),
    );
    await tester.pump();
    await drag.moveTo(
      tester.getCenter(find.byKey(const ValueKey('profile-major-letter-C'))),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('profile-major-active-letter')),
      findsOneWidget,
    );
    expect(
      tester.state<ScrollableState>(list).position.pixels,
      lessThan(afterJump),
    );
    await drag.up();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-major-active-letter')),
      findsNothing,
    );
    await tester.enterText(search, '软件');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-major-option-软件工程')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-major-option-计算机科学与技术')),
      findsNothing,
    );
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    final majorOption = find.byKey(
      const ValueKey('profile-major-option-计算机科学与技术'),
    );
    await tester.ensureVisible(majorOption);
    await tester.pumpAndSettle();
    await tester.tap(majorOption);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-major-scroll')), findsNothing);
    expect(find.text('编辑个人信息'), findsOneWidget);

    final backgroundChoice = find.byKey(const ValueKey('profile-background-2'));
    await tester.ensureVisible(backgroundChoice);
    await tester.pumpAndSettle();
    await tester.tap(backgroundChoice);
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('profile-save'));
    expect(
      find.descendant(of: find.byType(AppBar), matching: save),
      findsOneWidget,
    );
    expect(
      find.descendant(of: save, matching: find.byType(InkWell)),
      findsNothing,
    );
    final saveText = find.descendant(
      of: save,
      matching: find.byType(AnimatedDefaultTextStyle),
    );
    Color saveColor() =>
        tester.widget<AnimatedDefaultTextStyle>(saveText.first).style.color!;
    final idleColor = saveColor();
    final gesture = await tester.startGesture(tester.getCenter(save));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(saveColor(), idleColor);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(saveColor(), isNot(idleColor));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('编辑个人信息'), findsNothing);
    expect(find.text('小满'), findsOneWidget);
    expect(find.text('大三 · 计算机科学与技术'), findsOneWidget);
    final profile = Get.find<StudentProfileController>();
    expect(profile.nickname, '小满');
    expect(profile.grade, '大三');
    expect(profile.major, '计算机科学与技术');
    expect(profile.backgroundIndex, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('我的页背景图占据上半屏并向底部渐隐', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200)
      ..padding = const FakeViewPadding(top: 32);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    final backdrop = find.byKey(const ValueKey('profile-backdrop'));
    expect(backdrop, findsOneWidget);
    final rect = tester.getRect(backdrop);
    expect(rect.top, 0);
    expect(rect.height, closeTo(600, 30));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('profile-page-title'))).dy,
      greaterThanOrEqualTo(32),
    );
    expect(tester.widget<ShaderMask>(backdrop).blendMode, BlendMode.dstIn);
    expect(
      find.descendant(
        of: backdrop,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.contains('profile_cover_'),
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('我的页显示图库头像与背景，编辑页提供头像裁剪入口', (tester) async {
    final imagePath = File(
      'assets/images/profile_cover_dawn.png',
    ).absolute.path;
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'student_profile_v1': ['西南科技大学', '小禾', '大二', '软件工程'],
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
    expect(find.byKey(const ValueKey('profile-avatar-reset')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-background-gallery')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('profile-avatar-icon-0')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设置栏按钮按下时背景色变化且不缩放', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('profile-reminder'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    final pressable = find
        .descendant(of: row, matching: find.byType(Pressable))
        .first;
    final box = find
        .descendant(of: pressable, matching: find.byType(DecoratedBox))
        .first;
    Color background() =>
        (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color!;

    expect(background().a, 0);
    expect(background().withValues(alpha: 1), AppColors.light.surfaceMuted);
    final quick = await tester.startGesture(tester.getCenter(pressable));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await quick.cancel();
    await tester.pumpAndSettle();
    expect(background().a, 0);

    final gesture = await tester.startGesture(tester.getCenter(pressable));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(background().a, 0);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 240));
    expect(background(), AppColors.light.surfaceMuted);
    expect(
      find.descendant(of: row, matching: find.byType(AnimatedScale)),
      findsNothing,
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(background().a, 0);
    expect(background().withValues(alpha: 1), AppColors.light.surfaceMuted);
  });

  testWidgets('设置栏按钮按压背景色有渐变过渡，不是瞬间跳变', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 1200);
    addTearDown(tester.view.reset);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: boundary, child: const QingheApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('profile-reminder'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    final rect = tester.getRect(row);
    final point = Offset(rect.left + 4, rect.center.dy);
    final idle = await pixelAt(tester, boundary, point);

    final gesture = await tester.startGesture(rect.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(await pixelAt(tester, boundary, point), idle);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final midway = await pixelAt(tester, boundary, point);
    await tester.pump(const Duration(milliseconds: 400));
    final full = await pixelAt(tester, boundary, point);

    expect(midway, isNot(idle));
    expect(midway, isNot(full));
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final fading = await pixelAt(tester, boundary, point);
    expect(fading, isNot(full));
    expect(fading, isNot(idle));
    await tester.pumpAndSettle();
    expect(await pixelAt(tester, boundary, point), idle);
  });
}
