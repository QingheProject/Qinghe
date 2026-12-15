import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/features/profile/views/profile_crop_page.dart';

void main() {
  test('裁剪区域按 cover 与缩放平移正确映射回原图', () {
    final square = profileCropSourceRect(
      viewport: const Size(200, 200),
      image: const Size(400, 400),
      transform: Matrix4.identity(),
    );
    expect(square, const Rect.fromLTRB(0, 0, 400, 400));

    final landscape = profileCropSourceRect(
      viewport: const Size(200, 200),
      image: const Size(800, 400),
      transform: Matrix4.identity(),
    );
    expect(landscape.left, closeTo(200, 0.01));
    expect(landscape.right, closeTo(600, 0.01));
    expect(landscape.top, closeTo(0, 0.01));
    expect(landscape.bottom, closeTo(400, 0.01));

    final zoomed = Matrix4.identity()
      ..setEntry(0, 0, 2)
      ..setEntry(1, 1, 2)
      ..setEntry(0, 3, -100)
      ..setEntry(1, 3, -100);
    final crop = profileCropSourceRect(
      viewport: const Size(200, 200),
      image: const Size(400, 400),
      transform: zoomed,
    );
    expect(crop.left, closeTo(100, 0.01));
    expect(crop.right, closeTo(300, 0.01));
    expect(crop.top, closeTo(100, 0.01));
    expect(crop.bottom, closeTo(300, 0.01));
  });

  testWidgets('裁剪页显示可缩放裁剪框与确认按钮', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const ProfileCropPage(
          imagePath: 'assets/images/profile_cover_dawn.png',
          title: '裁剪头像',
          aspectRatio: 1,
          outputWidth: 256,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('裁剪头像'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-crop-frame')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('使用这张图片'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
