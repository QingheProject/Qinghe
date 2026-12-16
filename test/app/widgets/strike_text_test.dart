import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/app/widgets/strike_text.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.lightFor(AppAccentTone.qinghe),
  home: Scaffold(body: Center(child: child)),
);

CustomPainter? _strikePainter(WidgetTester tester) {
  final paints = tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byType(StrikeText),
      matching: find.byType(CustomPaint),
    ),
  );
  for (final paint in paints) {
    final foreground = paint.foregroundPainter;
    if (foreground != null) return foreground;
  }
  return null;
}

void main() {
  testWidgets('完成时删除线随动画划出，取消完成时收回', (tester) async {
    var struck = false;
    late StateSetter setHostState;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return SizedBox(
              width: 200,
              child: StrikeText(
                '写作业',
                maxLines: 1,
                struck: struck,
                style: const TextStyle(fontSize: 16),
              ),
            );
          },
        ),
      ),
    );
    expect(_strikePainter(tester), isNull);

    setHostState(() => struck = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(_strikePainter(tester), isNotNull);

    await tester.pumpAndSettle();
    expect(_strikePainter(tester), isNotNull);

    setHostState(() => struck = false);
    await tester.pumpAndSettle();
    expect(_strikePainter(tester), isNull);
  });
}
