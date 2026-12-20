import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/features/schedule/controllers/schedule_controller.dart';
import 'package:qinghe_app/features/schedule/widgets/schedule_view_switcher.dart';

void main() {
  testWidgets('日周切换：分段撑满高度并对齐，选中块带动画滑动', (tester) async {
    var mode = ScheduleViewMode.week;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: ScheduleViewSwitcher(
                mode: mode,
                onChanged: (value) => setState(() => mode = value),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final weekSegment = tester.getRect(
      find.byKey(const ValueKey('schedule-view-week')),
    );
    final weekText = tester.getRect(find.text('周'));
    final indicator = find.byKey(const ValueKey('schedule-view-indicator'));
    // 分段撑满内高，文字在分段里垂直居中。
    expect(weekSegment.height, closeTo(28, 0.1));
    expect(weekText.center.dy, closeTo(weekSegment.center.dy, 0.5));
    // 选中块初始停在第 2 段（周）。
    expect(tester.getRect(indicator).left, closeTo(weekSegment.left, 0.1));

    await tester.tap(find.byKey(const ValueKey('schedule-view-day')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final midLeft = tester.getRect(indicator).left;
    // 动画进行到一半：选中块在途中，不在两端。
    expect(midLeft, lessThan(weekSegment.left));
    expect(midLeft, greaterThan(weekSegment.left - 40));
    await tester.pumpAndSettle();
    expect(tester.getRect(indicator).left, closeTo(weekSegment.left - 40, 0.1));
    expect(mode, ScheduleViewMode.day);
  });
}
