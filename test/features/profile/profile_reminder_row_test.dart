import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () =>
        SharedPreferences.setMockInitialValues({'onboarding_completed': true}),
  );
  tearDown(Get.reset);

  testWidgets('「课程提醒」行及设置按钮不再显示说明文字', (tester) async {
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pumpAndSettle();

    final scrollable = find
        .descendant(
          of: find.byKey(const ValueKey('profile-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final row = find.byKey(const ValueKey('profile-reminder'));
    await tester.scrollUntilVisible(row, 160, scrollable: scrollable);
    expect(row, findsOneWidget);
    expect(find.text('课前 15 分钟提醒'), findsNothing);
    expect(find.text('已关闭'), findsNothing);
    expect(find.text('课表、考试与成绩'), findsNothing);
    expect(find.text('版本、项目与作者'), findsNothing);
    expect(find.textContaining(r'${'), findsNothing);
  });
}
