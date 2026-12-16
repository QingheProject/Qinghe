import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/app.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/import/timetable_qr_codec.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/features/qr_transfer/views/qr_scan_page.dart';
import 'package:qinghe_app/features/qr_transfer/views/timetable_qr_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

SemesterConfig _config() => SemesterConfig(
  name: '示例学期',
  week1Monday: DateTime(2026, 11, 16),
  weekCount: 18,
  periodStartTimes: const ['08:00', '08:55', '10:00', '10:55', '14:00'],
  periodDurationMinutes: 45,
);

Timetable _table() => Timetable(
  id: 't1',
  config: _config(),
  rules: [
    TimetableRule(
      id: 'R1',
      courseId: 'C1',
      name: '示例课程甲',
      weekday: 1,
      weeks: const [1, 2, 3],
      startPeriod: 1,
      endPeriod: 2,
      location: '教一 101',
    ),
  ],
  exams: [
    TimetableExam(
      id: 'E1',
      courseName: '示例课程甲',
      date: DateTime(2026, 12, 20),
      startMinute: 9 * 60,
      endMinute: 11 * 60,
      location: '教二 202',
      seat: '18',
    ),
  ],
);

Map<String, Object> _seededPrefs() {
  final import = TimetableImport(_table().rules, config: _table().config);
  return {
    'onboarding_completed': true,
    'local_timetables_v1': jsonEncode({
      'activeId': 't1',
      'tables': [
        {
          'id': 't1',
          ...import.toJson(),
          'exams': [for (final exam in _table().exams) exam.toJson()],
        },
      ],
    }),
  };
}

Widget _withReducedMotion(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child,
  ),
);

void main() {
  tearDown(Get.reset);

  testWidgets('首页右上角提供扫码入口，课表设置可生成课表二维码', (tester) async {
    SharedPreferences.setMockInitialValues(_seededPrefs());
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('home-qr-scan')), findsOneWidget);
    expect(find.byIcon(AppIcons.scan), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-settings-button')));
    await tester.pumpAndSettle();

    final shareEntry = find.byKey(const ValueKey('schedule-settings-qr-share'));
    await tester.ensureVisible(shareEntry);
    await tester.pumpAndSettle();
    await tester.tap(shareEntry);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('timetable-qr-image')), findsOneWidget);
    expect(find.text('示例学期'), findsOneWidget);
    expect(find.text('1 条安排 · 1 场考试'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首页扫码入口在桌面打开平台不支持提示', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const QingheApp());
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await tester.tap(find.byKey(const ValueKey('home-qr-scan')));
      await tester.pumpAndSettle();
      expect(find.text('当前平台暂不支持扫码'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('课表二维码页在窄屏大字号下不溢出', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues(_seededPrefs());
    final repository = LocalTimetableRepository();
    await repository.load();
    Get.put(repository);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const TimetableQrPage()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('timetable-qr-image')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('扫码页支持闪光灯、图库识别并确认导入课表', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = LocalTimetableRepository();
    await repository.load();
    Get.put(repository);
    final raw = TimetableQrCodec.encode(_table());
    var torchToggles = 0;

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: _withReducedMotion(
          QrScanPage(
            scannerBuilder: (context, onDetected) =>
                const ColoredBox(color: Colors.black),
            galleryReader: () async => raw,
            torchToggler: () async => torchToggles++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const ValueKey('qr-scan-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('qr-scan-torch')), findsOneWidget);
    expect(find.byKey(const ValueKey('qr-scan-gallery')), findsOneWidget);
    final torchRect = tester.getRect(
      find.byKey(const ValueKey('qr-scan-torch')),
    );
    final galleryRect = tester.getRect(
      find.byKey(const ValueKey('qr-scan-gallery')),
    );
    expect(galleryRect.center.dx - torchRect.center.dx, greaterThan(100));

    await tester.tap(find.byKey(const ValueKey('qr-scan-torch')));
    await tester.pumpAndSettle();
    expect(torchToggles, 1);
    expect(find.byTooltip('关闭闪光灯'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('qr-scan-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('导入课表二维码'), findsOneWidget);
    expect(find.byKey(const ValueKey('qr-import-confirm')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('qr-import-confirm')));
    await tester.pumpAndSettle();
    expect(repository.active?.rules.single.name, '示例课程甲');
    expect(repository.active?.exams, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('扫码页识别到二维码后弹出确认并导入', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = LocalTimetableRepository();
    await repository.load();
    Get.put(repository);
    final raw = TimetableQrCodec.encode(_table());
    var detected = 0;

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: _withReducedMotion(
          QrScanPage(
            scannerBuilder: (context, onDetected) => Center(
              child: TextButton(
                key: const ValueKey('fake-scan-detect'),
                onPressed: () {
                  detected++;
                  onDetected(raw);
                },
                child: const Text('模拟扫码'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('fake-scan-detect')));
    await tester.pumpAndSettle();
    expect(detected, 1);
    expect(find.text('导入课表二维码'), findsOneWidget);
    expect(find.text('1 条安排 · 1 场考试'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('qr-import-confirm')));
    await tester.pumpAndSettle();
    expect(repository.active?.rules.single.name, '示例课程甲');
    expect(tester.takeException(), isNull);
  });

  testWidgets('扫码页取景框内有上下移动的扫描线', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: QrScanPage(
          scannerBuilder: (context, onDetected) =>
              const ColoredBox(color: Colors.black),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final line = find.byKey(const ValueKey('qr-scan-line'));
    final trail = find.byKey(const ValueKey('qr-scan-trail'));
    expect(line, findsOneWidget);
    expect(trail, findsOneWidget);
    final firstTop = tester.getTopLeft(line).dy;
    expect(tester.getRect(trail).bottom, closeTo(firstTop, 0.5));
    await tester.pump(const Duration(milliseconds: 450));
    final secondTop = tester.getTopLeft(line).dy;
    expect(secondTop, isNot(closeTo(firstTop, 0.1)));
    expect(tester.getRect(trail).bottom, closeTo(secondTop, 0.5));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('进入扫码页隐藏状态栏，离开时恢复', (tester) async {
    final calls = <bool>[];
    const channel = MethodChannel('dev.qinghe.qinghe_app/system_ui');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'setStatusBarVisible') {
            calls.add(call.arguments as bool);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: QrScanPage(
            scannerBuilder: (context, onDetected) =>
                const ColoredBox(color: Colors.black),
          ),
        ),
      );
      await tester.pump();
      expect(calls, [false]);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(calls, [false, true]);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
