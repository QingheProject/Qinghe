import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_button.dart';
import 'package:qinghe_app/app/widgets/app_field_label.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';

/// 个人信息编辑面板：头像、背景图、昵称、学校与年级，保存后立即生效。
Future<bool?> showProfileEditorSheet(BuildContext context) {
  return showAppSheet<bool>(
    context: context,
    builder: (_) => const ProfileEditorSheet(),
  );
}

class ProfileEditorSheet extends StatefulWidget {
  const ProfileEditorSheet({super.key});

  @override
  State<ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<ProfileEditorSheet> {
  final _profile = Get.find<StudentProfileController>();
  late final _nickname = TextEditingController(text: _profile.nickname);
  late final _grade = TextEditingController(text: _profile.grade);
  late String _school = _profile.school;
  late int _icon = _profile.avatarIcon % AppIcons.avatarChoices.length;
  late int _color =
      _profile.avatarColor %
      CoursePalette.colors(CourseColorScheme.qinghe).length;
  late int _background = _profile.backgroundIndex % ProfileCover.assets.length;
  bool _saving = false;

  @override
  void dispose() {
    _nickname.dispose();
    _grade.dispose();
    super.dispose();
  }

  Future<void> _pickSchool() async {
    // 路由按 void 注册，取通用返回值再自行校验，避免与路由泛型耦合。
    final picked = await Get.toNamed<Object?>(
      AppRoutes.schoolPicker,
      arguments: _school,
    );
    if (!mounted || picked is! String) return;
    setState(() => _school = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _profile.save(
        school: _school.trim(),
        nickname: _nickname.text.trim(),
        grade: _grade.text.trim(),
      );
      await _profile.saveAvatar(icon: _icon, color: _color);
      await _profile.saveBackground(_background);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, '个人信息保存失败，请重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final inset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: AppSheet(
        title: '编辑个人信息',
        subtitle: '修改头像、背景图、昵称、学校与年级。',
        maxHeightFactor: 0.9,
        footer: AppButton(
          key: const ValueKey('profile-save'),
          label: '保存',
          expand: true,
          onPressed: _saving ? null : _save,
        ),
        children: [
          Row(
            children: [
              StudentAvatar(iconIndex: _icon, colorIndex: _color, size: 64),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('头像', style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text('选择下面的图形和底色', style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Container(
            key: const ValueKey('profile-avatar-options'),
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (
                      var index = 0;
                      index < AppIcons.avatarChoices.length;
                      index++
                    )
                      _AvatarIconChoice(
                        key: ValueKey('profile-avatar-icon-$index'),
                        icon: AppIcons.avatarChoices[index],
                        selected: index == _icon,
                        onTap: () => setState(() => _icon = index),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (var index = 0; index < _toneCount; index++)
                      _AvatarColorChoice(
                        key: ValueKey('profile-avatar-color-$index'),
                        color: _toneColor(context, index),
                        selected: index == _color,
                        onTap: () => setState(() => _color = index),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          Text('背景图片', style: text.titleMedium),
          const SizedBox(height: AppSpace.sm),
          Row(
            key: const ValueKey('profile-background-options'),
            children: [
              for (var index = 0; index < ProfileCover.assets.length; index++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == ProfileCover.assets.length - 1
                          ? 0
                          : AppSpace.sm,
                    ),
                    child: _BackgroundChoice(
                      key: ValueKey('profile-background-$index'),
                      index: index,
                      selected: index == _background,
                      onTap: () => setState(() => _background = index),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          AppFieldLabel(
            label: '昵称',
            child: TextField(
              key: const ValueKey('profile-name-field'),
              controller: _nickname,
              maxLength: 32,
              textInputAction: TextInputAction.next,
              style: text.bodyMedium,
              decoration: const InputDecoration(
                hintText: '填写昵称',
                prefixIcon: Icon(AppIcons.user, size: 20),
                counterText: '',
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          AppFieldLabel(
            label: '学校',
            child: Pressable(
              key: const ValueKey('profile-school-field'),
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
              semanticLabel: _school.trim().isEmpty
                  ? '选择学校'
                  : '已选学校 ${_school.trim()}，点击更换',
              onTap: _saving ? null : _pickSchool,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(AppIcons.school, size: 20, color: colors.inkMuted),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          _school.trim().isEmpty ? '选择学校' : _school.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: _school.trim().isEmpty
                                ? colors.inkMuted
                                : colors.ink,
                          ),
                        ),
                      ),
                      Icon(
                        AppIcons.chevronRight,
                        size: 16,
                        color: colors.inkFaint,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          AppFieldLabel(
            label: '年级',
            child: TextField(
              key: const ValueKey('profile-grade-field'),
              controller: _grade,
              maxLength: 16,
              textInputAction: TextInputAction.done,
              style: text.bodyMedium,
              decoration: InputDecoration(
                hintText: '例如：2024级 / 大二',
                prefixIcon: const Icon(AppIcons.calendarCheck, size: 20),
                prefixIconColor: colors.inkMuted,
                counterText: '',
              ),
            ),
          ),
        ],
      ),
    );
  }

  int get _toneCount => CoursePalette.colors(CourseColorScheme.qinghe).length;

  Color _toneColor(BuildContext context, int index) {
    final tones = CoursePalette.colors(CourseColorScheme.qinghe);
    final base = tones[index % tones.length];
    return Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(base, Colors.white, 0.24)!
        : base;
  }
}

class _AvatarIconChoice extends StatelessWidget {
  const _AvatarIconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Pressable(
      color: selected ? colors.accentSoft : colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      semanticLabel: '选择头像图形',
      selected: selected,
      onTap: onTap,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Icon(
          icon,
          size: 21,
          color: selected ? colors.accent : colors.inkMuted,
        ),
      ),
    );
  }
}

class _AvatarColorChoice extends StatelessWidget {
  const _AvatarColorChoice({
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Pressable(
      semanticLabel: '选择头像底色',
      selected: selected,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.fast),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.ink : Colors.transparent,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundChoice extends StatelessWidget {
  const _BackgroundChoice({
    required this.index,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      semanticLabel: '背景 ${ProfileCover.labelOf(index)}',
      selected: selected,
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.fast),
            height: 56,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? colors.accent : colors.line,
                width: selected ? 2 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Image.asset(
                ProfileCover.assetOf(index),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ProfileCover.labelOf(index),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: selected ? colors.accent : colors.inkMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
