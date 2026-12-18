import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';

/// 课表设置：把与课表相关的设置集中在这里，不再散落到别处。
class ScheduleSettingsPage extends StatelessWidget {
  const ScheduleSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = Get.isRegistered<LocalTimetableRepository>()
        ? Get.find<LocalTimetableRepository>()
        : null;
    final exams = repository?.active?.exams.length ?? 0;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('课表设置')),
      body: SafeArea(
        top: false,
        child: AppPageContent(
          child: ListView(
            key: const ValueKey('schedule-settings-scroll'),
            padding: AppPageContent.padding.copyWith(
              bottom: MediaQuery.paddingOf(context).bottom + AppSpace.xl,
            ),
            children: [
              AppListGroup(
                children: [
                  AppListRow(
                    key: const ValueKey('schedule-settings-appearance'),
                    icon: AppIcons.columns,
                    title: '课表外观',
                    subtitle: '尺寸、信息与间距',
                    onTap: () =>
                        Get.toNamed<void>(AppRoutes.scheduleAppearance),
                  ),
                  AppListRow(
                    key: const ValueKey('schedule-settings-import'),
                    icon: AppIcons.upload,
                    title: '导入数据',
                    subtitle: '课表、考试与成绩',
                    onTap: () => Get.toNamed<void>(AppRoutes.timetableImport),
                  ),
                  AppListRow(
                    key: const ValueKey('schedule-settings-qr-share'),
                    icon: AppIcons.qrCode,
                    title: '课表二维码',
                    subtitle: '生成二维码，扫码导入到另一台设备',
                    onTap: () => Get.toNamed<void>(AppRoutes.qrShare),
                  ),
                  AppListRow(
                    key: const ValueKey('schedule-settings-semester'),
                    icon: AppIcons.calendarCheck,
                    title: '学期与节次',
                    subtitle: '教学周与上课时间',
                    onTap: () => Get.toNamed<void>(AppRoutes.semesterConfig),
                  ),
                  AppListRow(
                    key: const ValueKey('schedule-settings-timetables'),
                    icon: AppIcons.table,
                    title: '课表管理',
                    subtitle: repository?.active == null
                        ? '尚未导入课表'
                        : '当前：${repository!.active!.config.name}',
                    onTap: () => Get.toNamed<void>(AppRoutes.timetables),
                  ),
                  AppListRow(
                    key: const ValueKey('schedule-settings-exams'),
                    icon: AppIcons.clock,
                    title: '考试信息',
                    subtitle: exams == 0 ? '尚未读取考试安排' : '$exams 场考试',
                    onTap: () => Get.toNamed<void>(AppRoutes.exams),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                '主题、课程提醒等应用级设置仍在「我的」页面。',
                style: text.labelSmall?.copyWith(
                  color: context.colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
