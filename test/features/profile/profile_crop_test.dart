import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/features/profile/views/profile_crop_page.dart';

void main() {
  test('整张图按 contain 摆放后，选择框能换算回原图区域', () {
    // 800×800 的方图放进 400×500 的区域，上下各留 50。
    final source = cropSourceRect(
      imageRect: const Rect.fromLTWH(0, 50, 400, 400),
      selection: const Rect.fromLTWH(100, 150, 200, 200),
      imageSize: const Size(800, 800),
    );
    expect(source, const Rect.fromLTRB(200, 200, 600, 600));
  });

  testWidgets('裁剪页完整显示图片，带选择框且确认按钮可用', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const ProfileCropPage(
            imagePath: 'assets/images/profile_cover_dawn.png',
            title: '裁剪头像',
            aspectRatio: 1,
            outputWidth: 256,
            circle: true,
          ),
        ),
      );
      // 让图片尺寸解码完成。
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(find.text('裁剪头像'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-crop-frame')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-crop-selection')),
      findsOneWidget,
    );
    expect(find.text('使用这张图片'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
