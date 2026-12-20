import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/app_tag.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/services/notifications/course_notifications.dart';

/// 课表切换抽屉：列出全部课表，点一下即切换；也可以进入课表管理。
Future<void> showTimetableSwitchSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => const _TimetableSwitchSheet(),
  );
}

class _TimetableSwitchSheet extends StatelessWidget {
  const _TimetableSwitchSheet();

  Future<void> _switchTo(BuildContext context, Timetable table) async {
    final repository = Get.find<LocalTimetableRepository>();
    try {
      await repository.setActive(table.id);
    } on FormatException catch (error) {
      if (context.mounted) await showAppToast(context, error.message);
      return;
    }
    if (context.mounted) {
      // 先关掉抽屉再提示，避免提示的异步等待拖住关闭。
      Navigator.of(context).pop();
      unawaited(showAppToast(context, '已切换到「${table.config.name}」'));
    }
    // 提醒排期放在抽屉关闭之后，避免卡住切换。
    if (Get.isRegistered<CourseNotifications>()) {
      await Get.find<CourseNotifications>().sync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Obx(() {
      final repository = Get.isRegistered<LocalTimetableRepository>()
          ? Get.find<LocalTimetableRepository>()
          : null;
      final tables = repository?.timetables ?? const <Timetable>[];
      final activeId = repository?.active?.id;
      return AppSheet(
        title: '切换课表',
        note: '重命名、删除或新建课表在「课表管理」里完成。',
        children: [
          if (tables.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xl),
              child: Column(
                children: [
                  Icon(AppIcons.table, size: 22, color: colors.inkFaint),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '还没有课表，导入或新建一份就能在这里切换。',
                    style: text.bodySmall?.copyWith(color: colors.inkMuted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            AppListGroup(
              children: [
                for (final table in tables)
                  AppListRow(
                    key: ValueKey('switch-timetable-${table.id}'),
                    icon: table.id == activeId
                        ? AppIcons.calendarCheck
                        : AppIcons.calendar,
                    title: table.config.name,
                    subtitle:
                        '${table.config.weekCount} 周 · ${table.rules.length} 条安排',
                    onTap: table.id == activeId
                        ? null
                        : () => _switchTo(context, table),
                    trailing: table.id == activeId
                        ? const AppTag(label: '当前', tone: AppTagTone.accent)
                        : null,
                  ),
              ],
            ),
          const SizedBox(height: AppSpace.md),
          AppListGroup(
            children: [
              AppListRow(
                key: const ValueKey('switch-timetable-manage'),
                icon: AppIcons.table,
                title: '课表管理',
                subtitle: '重命名、删除或新建课表',
                onTap: () {
                  Navigator.of(context).pop();
                  Get.toNamed<void>(AppRoutes.timetables);
                },
              ),
            ],
          ),
        ],
      );
    });
  }
}
