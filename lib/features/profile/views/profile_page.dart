import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/features/profile/widgets/profile_editor_sheet.dart';
import 'package:qinghe_app/features/profile/widgets/profile_header.dart';
import 'package:qinghe_app/features/profile/widgets/semester_progress_card.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final timetables = Get.find<LocalTimetableRepository>();
    final profile = Get.find<StudentProfileController>();

    Future<void> editProfile() async {
      final saved = await showProfileEditorSheet(context);
      if (saved == true && context.mounted) {
        showAppToast(context, '个人信息已更新');
      }
    }

    return SafeArea(
      bottom: false,
      child: AppPageContent(
        child: ListView(
          key: const ValueKey('profile-scroll'),
          padding: AppPageContent.padding.copyWith(
            bottom:
                MediaQuery.paddingOf(context).bottom +
                AppSpace.xl +
                AppSpace.xs,
          ),
          children: [
            const AppPageHeader(title: '我的'),
            const SizedBox(height: AppSpace.xl),
            Obx(
              () => ProfileHeader(
                nickname: profile.nickname,
                school: profile.school,
                grade: profile.grade,
                avatarIcon: profile.avatarIcon,
                avatarColor: profile.avatarColor,
                backgroundIndex: profile.backgroundIndex,
                avatarImagePath: profile.avatarImagePath,
                backgroundImagePath: profile.backgroundImagePath,
                onEdit: editProfile,
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            Obx(() {
              final timetable = timetables.active;
              return SemesterProgressCard(
                key: const ValueKey('profile-semester-dial'),
                timetable: timetable,
                now: DateTime.now(),
                onTap: () {
                  if (timetable == null) {
                    Get.toNamed<void>(AppRoutes.timetableImport);
                    return;
                  }
                  Get.find<ShellController>().selectSection(1);
                },
              );
            }),
            const SizedBox(height: AppSpace.xl),
            AppListGroup(
              title: '设置',
              children: [
                AppListRow(
                  icon: AppIcons.palette,
                  title: '外观',
                  onTap: () => Get.toNamed<void>(AppRoutes.appearance),
                ),
                AppListRow(
                  key: const ValueKey('profile-reminder'),
                  icon: AppIcons.notifications,
                  title: '课程提醒',
                  onTap: () => Get.toNamed<void>(AppRoutes.reminders),
                ),
                AppListRow(
                  icon: AppIcons.upload,
                  title: '导入数据',
                  onTap: () => Get.toNamed<void>(AppRoutes.timetableImport),
                ),
                AppListRow(
                  icon: AppIcons.info,
                  title: '关于青禾',
                  onTap: () => Get.toNamed<void>(AppRoutes.about),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
