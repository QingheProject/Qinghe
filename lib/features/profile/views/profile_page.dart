import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';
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
      final saved = await Get.toNamed<Object?>(AppRoutes.profileEdit);
      if (saved == true && context.mounted) {
        showAppToast(context, '个人信息已更新');
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Theme.of(context).colorScheme.surface,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: constraints.maxHeight * 0.5,
                child: Obx(
                  () => IgnorePointer(
                    child: _ProfileBackdrop(
                      backgroundIndex: profile.backgroundIndex,
                      imagePath: profile.backgroundImagePath,
                    ),
                  ),
                ),
              ),
              SafeArea(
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
                      AppPageHeader(
                        title: '我的',
                        titleKey: const ValueKey('profile-page-title'),
                        titleColor: Colors.white,
                        trailing: _ProfileEditAction(onTap: editProfile),
                      ),
                      const SizedBox(height: AppSpace.xl),
                      Obx(
                        () => ProfileHeader(
                          nickname: profile.nickname,
                          school: profile.school,
                          grade: profile.grade,
                          major: profile.major,
                          avatarImagePath: profile.avatarImagePath,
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
                            onTap: () =>
                                Get.toNamed<void>(AppRoutes.appearance),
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
                            onTap: () =>
                                Get.toNamed<void>(AppRoutes.timetableImport),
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
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 我的页标题右侧的编辑入口，落在背景图上。
class _ProfileEditAction extends StatelessWidget {
  const _ProfileEditAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      key: const ValueKey('profile-edit-button'),
      onTap: onTap,
      semanticLabel: '编辑个人信息',
      borderRadius: BorderRadius.circular(AppRadius.sm),
      color: Colors.white.withValues(alpha: 0.16),
      pressedColor: Colors.white.withValues(alpha: 0.28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.edit, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text('编辑', style: text.labelSmall?.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// 我的页顶部背景：占据上半屏，并在底部渐隐到页面底色。
class _ProfileBackdrop extends StatelessWidget {
  const _ProfileBackdrop({
    required this.backgroundIndex,
    required this.imagePath,
  });

  final int backgroundIndex;
  final String imagePath;

  @override
  Widget build(BuildContext context) {
    final canvas = context.colors.canvas;
    return Stack(
      key: const ValueKey('profile-backdrop'),
      fit: StackFit.expand,
      children: [
        ProfileCoverImage(
          backgroundIndex: backgroundIndex,
          imagePath: imagePath,
        ),
        // 顶部压暗，白字才看得清。
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x8A000000), Color(0x33000000), Color(0x00000000)],
              stops: [0, 0.58, 1],
            ),
          ),
        ),
        // 底部渐隐到页面底色；用渐变叠一层，代替 ShaderMask 的离屏合成。
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                canvas.withValues(alpha: 0),
                canvas.withValues(alpha: 0),
                canvas,
              ],
              stops: const [0, 0.58, 1],
            ),
          ),
        ),
      ],
    );
  }
}
