import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';

/// 可点击容器：只负责点击与辅助功能，不绘制 Material 的水波纹或按压高亮。
class Pressable extends StatelessWidget {
  const Pressable({
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.selected,
    this.color = Colors.transparent,
    this.borderRadius = BorderRadius.zero,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool? selected;
  final Color color;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final transparent = color.a == 0;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: semanticLabel,
      child: Material(
        animationDuration: AppMotion.of(context, AppMotion.medium),
        type: transparent ? MaterialType.transparency : MaterialType.canvas,
        color: transparent ? null : color,
        borderRadius: transparent ? null : borderRadius,
        clipBehavior: transparent ? Clip.none : Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: child,
        ),
      ),
    );
  }
}
