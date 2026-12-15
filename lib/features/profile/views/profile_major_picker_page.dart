import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/features/profile/widgets/profile_options.dart';

/// 单独的专业选择页，选好后返回「编辑个人信息」。
class ProfileMajorPickerPage extends StatelessWidget {
  const ProfileMajorPickerPage({required this.selected, super.key});

  final String selected;

  void _pick(String major) => Get.back<Object?>(result: major);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return AppFormPage(
      title: '选择专业',
      scrollKey: const ValueKey('profile-major-scroll'),
      children: [
        Text('选择你的专业，保存后会显示在个人信息中。', style: text.bodySmall),
        const SizedBox(height: AppSpace.lg),
        AppListGroup(
          dividerIndent: 16,
          children: [
            for (final major in ProfileOptions.majors)
              AppListRow(
                key: ValueKey('profile-major-option-$major'),
                title: major,
                trailing: major == selected
                    ? Icon(AppIcons.check, size: 18, color: colors.accent)
                    : null,
                onTap: () => _pick(major),
              ),
          ],
        ),
      ],
    );
  }
}
