import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/data/import/timetable_qr_codec.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';

/// 把当前课表生成一张二维码，供另一台设备扫码导入。
class TimetableQrPage extends StatelessWidget {
  const TimetableQrPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = Get.find<LocalTimetableRepository>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('课表二维码')),
      body: SafeArea(
        top: false,
        child: Obx(() {
          final table = repository.active;
          if (table == null) {
            return const AppPageContent(
              child: AppEmptyState(
                icon: AppIcons.qrCode,
                title: '还没有课表',
                message: '先导入或添加课程，再生成课表二维码。',
              ),
            );
          }

          String? payload;
          String? issue;
          try {
            payload = TimetableQrCodec.encode(table);
          } on FormatException catch (error) {
            issue = error.message;
          }

          return AppPageContent(
            child: ListView(
              key: const ValueKey('qr-share-scroll'),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
              children: [
                if (issue != null)
                  AppPanel(
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: context.colors.accentSoft,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Icon(
                            AppIcons.error,
                            color: context.colors.accent,
                          ),
                        ),
                        const SizedBox(height: AppSpace.lg),
                        Text('无法生成二维码', style: text.titleMedium),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          issue,
                          textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(
                            color: context.colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  AppPanel(
                    child: Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final qrSize = math.min(
                              236.0,
                              math.max(120.0, constraints.maxWidth - 16),
                            );
                            return Container(
                              key: const ValueKey('timetable-qr-card'),
                              padding: const EdgeInsets.all(AppSpace.sm),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                              ),
                              child: QrImageView(
                                key: const ValueKey('timetable-qr-image'),
                                data: payload!,
                                version: QrVersions.auto,
                                size: qrSize,
                                padding: const EdgeInsets.all(10),
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.L,
                                semanticsLabel: '课表二维码',
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: Colors.black,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: Colors.black,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: AppSpace.lg),
                        Text(
                          table.config.name,
                          textAlign: TextAlign.center,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          '${table.rules.length} 条安排 · ${table.exams.length} 场考试',
                          textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(
                            color: context.colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  '打开另一台设备的青禾，点击首页右上角的扫码图标即可导入。',
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(
                    color: context.colors.inkMuted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
