import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';

/// 我的页面顶部个人信息：直接落在全幅背景图上，头像、昵称、学校和年级。
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.nickname,
    required this.school,
    required this.grade,
    required this.major,
    this.avatarImagePath = '',
    required this.onEdit,
    super.key,
  });

  final String nickname;
  final String school;
  final String grade;
  final String major;
  final String avatarImagePath;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = nickname.trim();
    final schoolText = school.trim();
    final gradeText = grade.trim();
    final majorText = major.trim();
    final studyText = [
      gradeText.isEmpty ? '未填写年级' : gradeText,
      majorText.isEmpty ? '未填写专业' : majorText,
    ].join(' · ');

    return Pressable(
      key: const ValueKey('profile-card'),
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      semanticLabel:
          '个人信息，'
          '${name.isEmpty ? '未填写昵称' : name}，'
          '学校${schoolText.isEmpty ? '未填写' : schoolText}，'
          '年级${gradeText.isEmpty ? '未填写' : gradeText}，'
          '专业${majorText.isEmpty ? '未填写' : majorText}，点击编辑',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Row(
          children: [
            StudentAvatar(
              imagePath: avatarImagePath,
              size: 72,
              outlineColor: Colors.white.withValues(alpha: 0.78),
              outlineWidth: 2,
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name.isEmpty ? '未填写昵称' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MetaLine(
                    icon: AppIcons.school,
                    label: schoolText.isEmpty ? '未填写学校' : schoolText,
                    filled: schoolText.isNotEmpty,
                  ),
                  const SizedBox(height: 4),
                  _MetaLine(
                    icon: AppIcons.calendarCheck,
                    label: studyText,
                    filled: gradeText.isNotEmpty || majorText.isNotEmpty,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.icon,
    required this.label,
    required this.filled,
  });

  final IconData icon;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: filled ? 0.92 : 0.66);
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
