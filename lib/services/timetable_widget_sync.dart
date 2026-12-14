import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/utils/formatters.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';

class TimetableWidgetSync extends GetxService {
  TimetableWidgetSync(this._appearance);

  static const _channel = MethodChannel(
    'dev.qinghe.qinghe_app/timetable_widgets',
  );
  final AppearanceController _appearance;
  Future<void> _pending = Future<void>.value();
  Timetable? _timetable;
  Worker? _appearanceWorker;
  Timer? _appearanceRefresh;

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  @override
  void onInit() {
    super.onInit();
    if (!_supported) return;
    _appearanceWorker = everAll(
      [
        _appearance.themeMode,
        _appearance.accentTone,
        _appearance.courseColorScheme,
        _appearance.scheduleCourseSaturation,
        _appearance.scheduleCardOpacity,
        _appearance.scheduleCardRadius,
        _appearance.scheduleShowTime,
        _appearance.scheduleShowGridLines,
        _appearance.scheduleShowTopLine,
        _appearance.scheduleShowLocation,
      ],
      (_) {
        _appearanceRefresh?.cancel();
        _appearanceRefresh = Timer(const Duration(milliseconds: 200), _publish);
      },
    );
  }

  @override
  void onClose() {
    _appearanceWorker?.dispose();
    _appearanceRefresh?.cancel();
    super.onClose();
  }

  void publish(Timetable? timetable) {
    if (!_supported) return;
    _timetable = timetable;
    _appearanceRefresh?.cancel();
    _publish();
  }

  void _publish() {
    final snapshot = jsonEncode(_snapshot(_timetable));
    _pending = _pending.then((_) => _send(snapshot));
  }

  Map<String, Object> _snapshot(Timetable? timetable) {
    final appearance = _style();
    if (timetable == null) return {'appearance': appearance};
    final config = timetable.config;
    return {
      'firstDay': config.firstDay,
      'weekCount': config.weekCount,
      'periodCount': config.periodStartTimes.length,
      'periodStarts': config.periodStartTimes,
      'periodEnds': [
        for (final (index, _) in config.periodStartTimes.indexed)
          formatClock(
            config.startMinute(index + 1) + config.periodDurationMinutes,
          ),
      ],
      'appearance': appearance,
      'exams': [
        for (final exam in timetable.exams)
          {
            'date': TimetableExam.formatDay(exam.date),
            'name': exam.courseName,
            'time': exam.timeLabel,
            'location': exam.location,
            'seat': exam.seat,
          },
      ],
      'lessons': [
        for (final rule in timetable.rules)
          {
            'name': rule.name,
            'location': rule.location,
            'weekday': rule.weekday,
            'weeks': rule.weeks,
            'startPeriod': rule.startPeriod,
            'endPeriod': rule.endPeriod,
            'colorIndex': courseColorIndex(rule.courseId),
          },
      ],
    };
  }

  Map<String, Object> _style() {
    final light = AppColors.lightFor(_appearance.accentTone.value);
    final dark = AppColors.darkFor(_appearance.accentTone.value);
    final mode = _appearance.themeMode.value;
    final scheme = _appearance.courseColorScheme.value;
    final saturation = _appearance.scheduleCourseSaturation.value;
    final opacity = _appearance.scheduleCardOpacity.value;
    List<int> pair(Color day, Color night) => [
      (mode == AppearanceThemeMode.dark ? night : day).toARGB32(),
      (mode == AppearanceThemeMode.light ? day : night).toARGB32(),
    ];
    return {
      'surface': pair(light.surface, dark.surface),
      'ink': pair(light.ink, dark.ink),
      'muted': pair(light.inkMuted, dark.inkMuted),
      'accent': pair(light.accent, dark.accent),
      'onAccent': pair(light.onAccent, dark.onAccent),
      'todayColumn': pair(
        light.accentSoft.withValues(alpha: 0.55),
        dark.accentSoft.withValues(alpha: 0.55),
      ),
      'examBackground': pair(
        light.accentSoft.withValues(alpha: opacity),
        dark.accentSoft.withValues(alpha: opacity),
      ),
      'line': pair(light.line, dark.line),
      'showTime': _appearance.scheduleShowTime.value,
      'showGridLines': _appearance.scheduleShowGridLines.value,
      'showTopLine': _appearance.scheduleShowTopLine.value,
      'showLocation': _appearance.scheduleShowLocation.value,
      'radius': _appearance.scheduleCardRadius.value,
      'courses': List.generate(CoursePalette.colors(scheme).length, (index) {
        final day = CoursePalette.resolve(
          light,
          Brightness.light,
          index,
          scheme,
          saturation,
        );
        final night = CoursePalette.resolve(
          dark,
          Brightness.dark,
          index,
          scheme,
          saturation,
        );
        return {
          'background': pair(
            day.background.withValues(alpha: opacity),
            night.background.withValues(alpha: opacity),
          ),
          'foreground': pair(day.foreground, night.foreground),
        };
      }),
    };
  }

  static Future<void> _send(String snapshot) async {
    try {
      await _channel.invokeMethod<void>('replace', snapshot);
    } on MissingPluginException {
      // 小组件通道尚未接入时，课表仍可正常保存。
    } on PlatformException {
      // 下次加载或保存课表时再同步。
    }
  }
}
