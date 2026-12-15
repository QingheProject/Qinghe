import 'dart:async';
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
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/app/widgets/student_avatar.dart';
import 'package:qinghe_app/features/profile/views/profile_crop_page.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';
import 'package:qinghe_app/features/profile/widgets/profile_option_sheet.dart';
import 'package:qinghe_app/features/profile/widgets/profile_options.dart';
import 'package:qinghe_app/features/profile/widgets/profile_selector_field.dart';
import 'package:qinghe_app/services/profile_image_store.dart';

/// 个人信息编辑页：头像、背景图、昵称、学校、年级与专业。
class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _profile = Get.find<StudentProfileController>();
  late final _nickname = TextEditingController(text: _profile.nickname);
  late String _school = _profile.school;
  late String _grade = _profile.grade;
  late String _major = _profile.major;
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

  Future<void> _pickGrade() async {
    final picked = await showProfileOptionSheet(
      context: context,
      title: '选择年级',
      options: ProfileOptions.grades,
      selected: _grade,
      keyPrefix: 'profile-grade-option',
      note: '大五仅五年制专业可选。',
    );
    if (!mounted || picked == null) return;
    setState(() => _grade = picked);
  }

  Future<void> _pickMajor() async {
    final picked = await showProfileOptionSheet(
      context: context,
      title: '选择专业',
      options: ProfileOptions.majors,
      selected: _major,
      keyPrefix: 'profile-major-option',
    );
    if (!mounted || picked == null) return;
    setState(() => _major = picked);
  }

  Future<void> _pickAvatarImage() async {
    await _pickImage(
      title: '裁剪头像',
      aspectRatio: 1,
      outputWidth: 512,
      maxWidth: 1024,
      maxHeight: 1024,
      onPicked: (path) {
        setState(() {
          _avatarImagePath = path;
          _avatarImageChanged = true;
        });
      },
    );
  }

  Future<void> _pickBackgroundImage() async {
    await _pickImage(
      title: '裁剪背景',
      aspectRatio: 16 / 9,
      outputWidth: 1280,
      maxWidth: 1920,
      maxHeight: 1200,
      onPicked: (path) {
        setState(() {
          _backgroundImagePath = path;
          _backgroundImageChanged = true;
        });
      },
    );
  }

  Future<void> _pickImage({
    required String title,
    required double aspectRatio,
    required int outputWidth,
    required double maxWidth,
    required double maxHeight,
    required ValueChanged<String> onPicked,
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
        grade: _grade,
        major: _major,
      );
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
    final text = Theme.of(context).textTheme;
    return AppFormPage(
      title: '编辑个人信息',
      scrollKey: const ValueKey('profile-edit-scroll'),
      actions: [
        _ProfileSaveAction(
          key: const ValueKey('profile-save'),
          saving: _saving,
          onPressed: _save,
        ),
      ],
      children: [
        AppPanel(
          child: Column(
            children: [
              StudentAvatar(imagePath: _avatarImagePath, size: 96),
              const SizedBox(height: AppSpace.lg),
              AppButton(
                key: const ValueKey('profile-avatar-gallery'),
                label: _avatarImagePath.isEmpty ? '从图库选择头像' : '更换头像',
                icon: AppIcons.gallery,
                tone: AppButtonTone.secondary,
                expand: true,
                onPressed: _saving || _picking ? null : _pickAvatarImage,
              ),
              if (_avatarImagePath.isNotEmpty) ...[
                const SizedBox(height: AppSpace.sm),
                AppButton(
                  key: const ValueKey('profile-avatar-reset'),
                  label: '使用默认头像',
                  tone: AppButtonTone.quiet,
                  dense: true,
                  expand: true,
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          _avatarImagePath = '';
                          _avatarImageChanged = false;
                        }),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppFieldLabel(
          label: '背景图片',
          child: Row(
            key: const ValueKey('profile-background-options'),
            children: [
              for (var index = 0; index < ProfileCover.assets.length; index++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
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
        ),
        const SizedBox(height: AppSpace.lg),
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
          child: ProfileSelectorField(
            key: const ValueKey('profile-school-field'),
            icon: AppIcons.school,
            label: '学校',
            value: _school.trim(),
            placeholder: '选择学校',
            onTap: _saving ? null : _pickSchool,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppFieldLabel(
          label: '年级',
          child: ProfileSelectorField(
            key: const ValueKey('profile-grade-field'),
            icon: AppIcons.calendarCheck,
            label: '年级',
            value: _grade,
            placeholder: '选择年级',
            onTap: _saving ? null : _pickGrade,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppFieldLabel(
          label: '专业',
          child: ProfileSelectorField(
            key: const ValueKey('profile-major-field'),
            icon: AppIcons.book,
            label: '专业',
            value: _major,
            placeholder: '选择专业',
            onTap: _saving ? null : _pickMajor,
          ),
        ),
      ],
    );
  }
}

/// 顶栏文字保存按钮：按下只改变文字颜色，不绘制背景或水波纹。
class _ProfileSaveAction extends StatefulWidget {
  const _ProfileSaveAction({
    required this.saving,
    required this.onPressed,
    super.key,
  });

  final bool saving;
  final VoidCallback onPressed;

  @override
  State<_ProfileSaveAction> createState() => _ProfileSaveActionState();
}

class _ProfileSaveActionState extends State<_ProfileSaveAction> {
  bool _pressed = false;
  Timer? _pressTimer;
  Offset? _downPosition;

  bool get _enabled => !widget.saving;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _schedulePress(PointerDownEvent event) {
    if (!_enabled) return;
    _downPosition = event.position;
    _pressTimer?.cancel();
    _pressTimer = Timer(AppMotion.pressDelay, () {
      if (!mounted || _downPosition == null) return;
      _setPressed(true);
    });
  }

  void _cancelPress() {
    _pressTimer?.cancel();
    _pressTimer = null;
    _downPosition = null;
    _setPressed(false);
  }

  void _onPointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down == null) return;
    if ((event.position - down).distance > 12) _cancelPress();
  }

  @override
  void dispose() {
    _pressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final color = !_enabled
        ? colors.inkFaint
        : _pressed
        ? colors.accent.withValues(alpha: 0.55)
        : colors.accent;
    return Semantics(
      button: true,
      enabled: _enabled,
      child: Listener(
        onPointerDown: _enabled ? _schedulePress : null,
        onPointerMove: _enabled ? _onPointerMove : null,
        onPointerUp: _enabled ? (_) => _cancelPress() : null,
        onPointerCancel: _enabled ? (_) => _cancelPress() : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? widget.onPressed : null,
          onTapCancel: _enabled ? _cancelPress : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.of(
                  context,
                  const Duration(milliseconds: 200),
                ),
                style: (text.labelLarge ?? const TextStyle()).copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
                child: const Text('保存'),
              ),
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
