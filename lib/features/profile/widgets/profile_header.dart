import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';

/// 我的页面顶部个人信息卡：背景图、头像、昵称、学校和年级。
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.nickname,
    required this.school,
    required this.grade,
    required this.major,
    required this.backgroundIndex,
    this.avatarImagePath = '',
    this.backgroundImagePath = '',
    required this.onEdit,
    super.key,
  });

  final String nickname;
  final String school;
  final String grade;
  final String major;
  final int backgroundIndex;
  final String avatarImagePath;
  final String backgroundImagePath;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = nickname.trim();
    final schoolText = school.trim();
    final gradeText = grade.trim();
    final majorText = major.trim();
    final radius = BorderRadius.circular(AppRadius.xl);

    return Pressable(
      key: const ValueKey('profile-card'),
      onTap: onEdit,
      borderRadius: radius,
      semanticLabel:
          '个人信息，'
          '${name.isEmpty ? '未填写昵称' : name}，'
          '学校${schoolText.isEmpty ? '未填写' : schoolText}，'
          '年级${gradeText.isEmpty ? '未填写' : gradeText}，'
          '专业${majorText.isEmpty ? '未填写' : majorText}，点击编辑',
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: ProfileCoverImage(
                backgroundIndex: backgroundIndex,
                imagePath: backgroundImagePath,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.58),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        '个人信息',
                        style: text.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const Spacer(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                AppIcons.edit,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '编辑',
                                style: text.labelSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: [
                      StudentAvatar(
                        imagePath: avatarImagePath,
                        size: 66,
                        outlineColor: Colors.white.withValues(alpha: 0.7),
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
                              label: gradeText.isEmpty ? '未填写年级' : gradeText,
                              filled: gradeText.isNotEmpty,
                            ),
                            const SizedBox(height: 4),
                            _MetaLine(
                              icon: AppIcons.book,
                              label: majorText.isEmpty ? '未填写专业' : majorText,
                              filled: majorText.isNotEmpty,
                            ),
                          ],
                        ),
                      ),
                    ],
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
