import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 圆形个人头像：默认使用单一头像图形，也可以显示从图库选择的图片。
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    this.imagePath = '',
    this.size = 56,
    this.onTap,
    this.semanticLabel,
    this.outlineColor,
    this.outlineWidth = 1,
    super.key,
  });

  final String imagePath;
  final double size;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// 覆盖默认描边颜色，用于放在背景图上时提高对比度。
  final Color? outlineColor;
  final double outlineWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(size / 2);
    final border = Border.all(
      color: outlineColor ?? colors.line,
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
          AppIcons.user,
          key: const ValueKey('default-avatar'),
          size: size * 0.46,
          color: colors.accent,
        ),
      ),
    );

    final body = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.medium),
      curve: AppMotion.emphasized,
      width: size,
      height: size,
      decoration: BoxDecoration(color: colors.accentSoft, borderRadius: radius),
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
