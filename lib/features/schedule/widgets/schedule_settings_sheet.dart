import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/data/repositories/local_todo_repository.dart';

/// 课表设置抽屉：把与课表相关的设置集中在这里，不再散落到别处。
Future<void> showScheduleSettingsSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final repository = Get.isRegistered<LocalTimetableRepository>()
        ? Get.find<LocalTimetableRepository>()
        : null;
    final exams = repository?.active?.exams.length ?? 0;
    final todos = Get.isRegistered<LocalTodoRepository>()
        ? Get.find<LocalTodoRepository>()
        : null;
    final pendingTodos = todos == null
        ? 0
        : todos.items.where((item) => !item.done).length;

    void open(String route) {
      Navigator.of(context).pop();
      Get.toNamed<void>(route);
    }

    return AppSheet(
      title: '课表设置',
      note: '主题、课程提醒等应用级设置仍在「我的」页面。',
      children: [
        AppListGroup(
          children: [
            AppListRow(
              key: const ValueKey('schedule-settings-appearance'),
              icon: AppIcons.columns,
              title: '课表外观',
              subtitle: '尺寸、信息与间距',
              onTap: () => open(AppRoutes.scheduleAppearance),
            ),
            AppListRow(
              key: const ValueKey('schedule-settings-import'),
              icon: AppIcons.upload,
              title: '导入数据',
              subtitle: '课表、考试与成绩',
              onTap: () => open(AppRoutes.timetableImport),
            ),
            AppListRow(
              key: const ValueKey('schedule-settings-qr-share'),
              icon: AppIcons.qrCode,
              title: '课表二维码',
              subtitle: '生成二维码，扫码导入到另一台设备',
              onTap: () => open(AppRoutes.qrShare),
            ),
            AppListRow(
              key: const ValueKey('schedule-settings-semester'),
              icon: AppIcons.calendarCheck,
              title: '学期与节次',
              subtitle: '教学周与上课时间',
              onTap: () => open(AppRoutes.semesterConfig),
            ),
            AppListRow(
              key: const ValueKey('schedule-settings-exams'),
              icon: AppIcons.clock,
              title: '考试信息',
              subtitle: exams == 0 ? '尚未读取考试安排' : '$exams 场考试',
              onTap: () => open(AppRoutes.exams),
            ),
            AppListRow(
              key: const ValueKey('schedule-settings-todos'),
              icon: AppIcons.todo,
              title: '待办事项',
              subtitle: pendingTodos == 0 ? '暂无待完成事项' : '$pendingTodos 项待完成',
              onTap: () => open(AppRoutes.todos),
            ),
          ],
        ),
      ],
    );
  }
}
