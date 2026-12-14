import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 个人头像：支持内置图形头像与从图库选择的自定义图片。
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    required this.iconIndex,
    required this.colorIndex,
    this.imagePath = '',
    this.size = 56,
    this.onTap,
    this.semanticLabel,
    this.outlineColor,
    this.outlineWidth = 1,
    super.key,
  });

  final int iconIndex;
  final int colorIndex;
  final String imagePath;
  final double size;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// 覆盖默认描边颜色，用于放在背景图上时提高对比度。
  final Color? outlineColor;
  final double outlineWidth;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tones = CoursePalette.colors(CourseColorScheme.qinghe);
    final base = tones[colorIndex % tones.length];
    final background = Color.alphaBlend(
      base.withValues(alpha: dark ? 0.34 : 0.20),
      context.colors.surface,
    );
    final foreground = dark
        ? Color.lerp(base, Colors.white, 0.48)!
        : Color.lerp(base, Colors.black, 0.16)!;
    final radius = BorderRadius.circular(size * 0.34);
    final icon =
        AppIcons.avatarChoices[iconIndex % AppIcons.avatarChoices.length];
    final border = Border.all(
      color: outlineColor ?? foreground.withValues(alpha: 0.18),
      width: outlineColor == null ? 1 : outlineWidth,
    );

    final iconBody = Center(
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: animation.drive(
              Tween<double>(
                begin: 0.82,
                end: 1,
              ).chain(CurveTween(curve: AppMotion.springOut)),
            ),
            child: child,
          ),
        ),
        child: Icon(
          icon,
          key: ValueKey('$iconIndex-$colorIndex'),
          size: size * 0.44,
          color: foreground,
        ),
      ),
    );

    final body = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.medium),
      curve: AppMotion.emphasized,
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: radius),
      foregroundDecoration: BoxDecoration(borderRadius: radius, border: border),
      child: ClipRRect(
        borderRadius: radius,
        child: imagePath.isEmpty
            ? iconBody
            : Image.file(
                File(imagePath),
                key: ValueKey(imagePath),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => iconBody,
              ),
      ),
    );

    if (onTap == null) return body;
    return Semantics(
      button: true,
      label: semanticLabel ?? '更换头像',
      child: ExcludeSemantics(
        child: Pressable(onTap: onTap, borderRadius: radius, child: body),
      ),
    );
  }
}
