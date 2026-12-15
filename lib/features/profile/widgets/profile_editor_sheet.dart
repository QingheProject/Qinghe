import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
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
import 'package:qinghe_app/features/profile/views/profile_crop_page.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';
import 'package:qinghe_app/services/profile_image_store.dart';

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
  late String _avatarImagePath = _profile.avatarImagePath;
  late String _backgroundImagePath = _profile.backgroundImagePath;
  bool _avatarImageChanged = false;
  bool _backgroundImageChanged = false;
  bool _picking = false;
  bool _saving = false;
  final _picker = ImagePicker();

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

  Future<void> _pickAvatarImage() async {
    await _pickImage(
      title: '裁剪头像',
      aspectRatio: 1,
      outputWidth: 512,
      onPicked: (path) {
        setState(() {
          _avatarImagePath = path;
          _avatarImageChanged = true;
        });
      },
      maxWidth: 1024,
      maxHeight: 1024,
    );
  }

  Future<void> _pickBackgroundImage() async {
    await _pickImage(
      title: '裁剪背景',
      aspectRatio: 16 / 9,
      outputWidth: 1280,
      onPicked: (path) {
        setState(() {
          _backgroundImagePath = path;
          _backgroundImageChanged = true;
        });
      },
      maxWidth: 1920,
      maxHeight: 1200,
    );
  }

  Future<void> _pickImage({
    required String title,
    required double aspectRatio,
    required int outputWidth,
    required ValueChanged<String> onPicked,
    required double maxWidth,
    required double maxHeight,
  }) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: 88,
      );
      if (!mounted || picked == null) return;
      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) => ProfileCropPage(
            imagePath: picked.path,
            title: title,
            aspectRatio: aspectRatio,
            outputWidth: outputWidth,
          ),
        ),
      );
      if (!mounted || cropped == null) return;
      onPicked(cropped);
    } on Exception {
      if (mounted) showAppToast(context, '无法从图库选择图片，请重试。');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final avatarImage = _avatarImageChanged && _avatarImagePath.isNotEmpty
          ? await ProfileImageStore.persist(_avatarImagePath, prefix: 'avatar')
          : _avatarImagePath;
      final backgroundImage =
          _backgroundImageChanged && _backgroundImagePath.isNotEmpty
          ? await ProfileImageStore.persist(
              _backgroundImagePath,
              prefix: 'background',
            )
          : _backgroundImagePath;
      await _profile.save(
        school: _school.trim(),
        nickname: _nickname.text.trim(),
        grade: _grade.text.trim(),
      );
      await _profile.saveAvatar(icon: _icon, color: _color);
      await _profile.saveBackground(_background);
      await _profile.saveAvatarImage(avatarImage);
      await _profile.saveBackgroundImage(backgroundImage);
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
              StudentAvatar(
                iconIndex: _icon,
                colorIndex: _color,
                imagePath: _avatarImagePath,
                size: 64,
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('头像', style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text('选择图形、底色，或从图库选一张照片', style: text.bodySmall),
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
                        onTap: () => setState(() {
                          _icon = index;
                          _avatarImagePath = '';
                          _avatarImageChanged = false;
                        }),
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
                        onTap: () => setState(() {
                          _color = index;
                          _avatarImagePath = '';
                          _avatarImageChanged = false;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Pressable(
                  key: const ValueKey('profile-avatar-gallery'),
                  color: _avatarImagePath.isEmpty
                      ? colors.surface
                      : colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  semanticLabel: _avatarImagePath.isEmpty
                      ? '从图库选择头像'
                      : '更换图库头像',
                  selected: _avatarImagePath.isNotEmpty,
                  onTap: _saving || _picking ? null : _pickAvatarImage,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            AppIcons.gallery,
                            size: 18,
                            color: _avatarImagePath.isEmpty
                                ? colors.inkMuted
                                : colors.accent,
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Flexible(
                            child: Text(
                              _avatarImagePath.isEmpty
                                  ? '从图库选择头像'
                                  : '已选择图库头像，点击更换',
                              textAlign: TextAlign.center,
                              style: text.labelMedium?.copyWith(
                                color: _avatarImagePath.isEmpty
                                    ? colors.inkMuted
                                    : colors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                    padding: EdgeInsets.only(right: AppSpace.sm),
                    child: _BackgroundChoice(
                      key: ValueKey('profile-background-$index'),
                      index: index,
                      selected:
                          _backgroundImagePath.isEmpty && index == _background,
                      onTap: () => setState(() {
                        _background = index;
                        _backgroundImagePath = '';
                        _backgroundImageChanged = false;
                      }),
                    ),
                  ),
                ),
              Expanded(
                child: _BackgroundGalleryChoice(
                  key: const ValueKey('profile-background-gallery'),
                  imagePath: _backgroundImagePath,
                  onTap: _saving || _picking ? null : _pickBackgroundImage,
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

class _BackgroundGalleryChoice extends StatelessWidget {
  const _BackgroundGalleryChoice({
    required this.imagePath,
    required this.onTap,
    super.key,
  });

  final String imagePath;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final selected = imagePath.isNotEmpty;
    final placeholder = ColoredBox(
      color: colors.surfaceMuted,
      child: Center(
        child: Icon(AppIcons.gallery, size: 22, color: colors.inkMuted),
      ),
    );
    return Pressable(
      semanticLabel: selected ? '更换图库背景' : '从图库选择背景',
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
              child: imagePath.isEmpty
                  ? placeholder
                  : Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selected ? '已选图库' : '图库',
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
