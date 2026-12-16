import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/data/import/timetable_qr_codec.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';
import 'package:qinghe_app/data/models/timetable_rule.dart';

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
      teacher: '张老师',
    ),
    TimetableRule(
      id: 'R2',
      courseId: 'C2',
      name: '示例课程乙',
      weekday: 3,
      weeks: const [2, 4, 6, 8],
      startPeriod: 3,
      endPeriod: 4,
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

void main() {
  test('课表二维码可压缩编码并完整还原', () {
    final table = _table();
    final encoded = TimetableQrCodec.encode(table);
    expect(encoded, startsWith(TimetableQrCodec.prefix));
    expect(encoded.length, lessThanOrEqualTo(TimetableQrCodec.maxLength));

    final decoded = TimetableQrCodec.decode(encoded);
    expect(decoded.config.name, '示例学期');
    expect(decoded.config.week1Monday, DateTime(2026, 11, 16));
    expect(decoded.config.periodStartTimes, hasLength(5));
    expect(decoded.table.rules, hasLength(2));
    expect(decoded.table.rules.first.name, '示例课程甲');
    expect(decoded.table.rules.first.location, '教一 101');
    expect(decoded.exams, hasLength(1));
    expect(decoded.exams.single.courseName, '示例课程甲');
    expect(decoded.exams.single.seat, '18');
  });

  test('非青禾二维码和损坏数据会被拒绝', () {
    expect(
      () => TimetableQrCodec.decode('https://example.com'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => TimetableQrCodec.decode('${TimetableQrCodec.prefix}not-valid'),
      throwsA(isA<FormatException>()),
    );
  });

  test('过大的课表无法生成单张二维码', () {
    final rules = [
      for (var index = 0; index < 2000; index++)
        TimetableRule(
          id: 'R$index-${index * 7919}',
          courseId: 'C$index-${index * 104729}',
          name: '很长的示例课程名称 $index ${index * 17} ${index * 31}',
          weekday: index % 7 + 1,
          weeks: [index % 18 + 1],
          startPeriod: index % 5 + 1,
          endPeriod: index % 5 + 1,
          location: '教学楼 ${index * 13} 号 ${index * 29} 室',
          teacher: '教师 ${index * 43}',
          sourceNote: '教务系统导入记录 ${index * 53}',
        ),
    ];
    final table = Timetable(id: 'big', config: _config(), rules: rules);
    expect(
      () => TimetableQrCodec.encode(table),
      throwsA(isA<FormatException>()),
    );
  });

  test('二维码导入会生成与原课表合并的预览', () {
    final base = _table();
    final incoming = Timetable(
      id: 'other',
      config: _config(),
      rules: [
        TimetableRule(
          id: 'R1',
          courseId: 'C1',
          name: '改名后的课程',
          weekday: 2,
          weeks: const [1, 2, 3],
          startPeriod: 1,
          endPeriod: 2,
        ),
      ],
    );
    final plan = planTimetableQrImport(
      TimetableQrCodec.encode(incoming),
      base: base,
    );
    expect(plan.preview.updated, hasLength(1));
    expect(plan.preview.added, isEmpty);
    expect(plan.preview.config.name, '示例学期');
  });
}
