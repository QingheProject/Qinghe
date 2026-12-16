import 'dart:convert';
import 'dart:io';

import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/data/import/timetable_import_preview.dart';
import 'package:qinghe_app/data/models/semester_config.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';

/// 二维码中的课表数据：学期配置、课程安排与考试。
class TimetableQrData {
  const TimetableQrData({required this.table, required this.exams});

  final TimetableImport table;
  final List<TimetableExam> exams;

  SemesterConfig get config {
    final config = table.config;
    if (config == null) throw const FormatException('二维码中缺少学期配置。');
    return config;
  }
}

/// 压缩后的二维码导入计划，包含待写入的合并预览。
class TimetableQrImportPlan {
  const TimetableQrImportPlan({required this.data, required this.preview});

  final TimetableQrData data;
  final TimetableImportPreview preview;
}

/// 把课表编码成可放进单张二维码的短文本。
///
/// JSON 先经 zlib 压缩再转 URL 安全 Base64，常见课表可控制在二维码容量内。
abstract final class TimetableQrCodec {
  static const prefix = 'QH-TT1:';

  /// 二维码版本 40、L 级纠错的字节容量约 2953 字节，留一点余量。
  static const maxLength = 2900;

  static String encode(Timetable table) {
    final json = TimetableImport(table.rules, config: table.config).toJson();
    json['exams'] = [for (final exam in table.exams) exam.toJson()];
    final compressed = zlib.encode(utf8.encode(jsonEncode(json)));
    final body = base64Url.encode(compressed).replaceAll('=', '');
    final encoded = '$prefix$body';
    if (encoded.length > maxLength) {
      throw const FormatException('课表内容较多，单张二维码容纳不下。');
    }
    return encoded;
  }

  static TimetableQrData decode(String input) {
    final raw = input.trim();
    if (!raw.startsWith(prefix)) {
      throw const FormatException('这不是青禾课表二维码。');
    }
    final body = raw.substring(prefix.length);
    if (body.isEmpty) throw const FormatException('二维码内容为空。');
    try {
      final remainder = body.length % 4;
      final padded = remainder == 0
          ? body
          : body.padRight(body.length + (4 - remainder), '=');
      final text = utf8.decode(zlib.decode(base64Url.decode(padded)));
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('二维码内容格式无效。');
      }
      final table = TimetableImport.fromJson(decoded);
      final config = table.config;
      if (config == null) throw const FormatException('二维码中缺少学期配置。');
      for (final rule in table.rules) {
        rule.validateFor(config);
      }
      final exams = <TimetableExam>[];
      final rawExams = decoded['exams'];
      if (rawExams != null) {
        if (rawExams is! List) {
          throw const FormatException('二维码中的考试数据格式无效。');
        }
        for (final item in rawExams) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('二维码中的考试数据格式无效。');
          }
          exams.add(TimetableExam.fromJson(item));
        }
      }
      return TimetableQrData(table: table, exams: List.unmodifiable(exams));
    } on FormatException catch (error) {
      if (RegExp(r'[\u4e00-\u9fff]').hasMatch(error.message)) rethrow;
      throw const FormatException('二维码内容无法识别。');
    } on Object {
      throw const FormatException('二维码内容无法识别。');
    }
  }
}

/// 解析二维码并生成针对当前课表的合并预览。
TimetableQrImportPlan planTimetableQrImport(String raw, {Timetable? base}) {
  final data = TimetableQrCodec.decode(raw);
  final preview = TimetableImportPreview(
    base: base,
    config: data.config,
    incoming: data.table.rules,
  );
  return TimetableQrImportPlan(data: data, preview: preview);
}
