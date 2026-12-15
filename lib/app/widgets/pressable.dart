import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';

/// 可点击容器：自己处理点击与辅助功能，不使用 Material 的 InkWell 或水波纹。
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.selected,
    this.color = Colors.transparent,
    this.pressedColor,
    this.borderRadius = BorderRadius.zero,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool? selected;
  final Color color;

  /// 按下时的背景色；为空时按下不改变背景。
  final Color? pressedColor;
  final BorderRadius borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pressed && widget.onTap != null;
    Widget content = widget.child;
    if (widget.color.a > 0 || widget.pressedColor != null) {
      final background = pressed
          ? (widget.pressedColor ?? widget.color)
          : widget.color;
      final box = AnimatedContainer(
        duration: AppMotion.of(context, const Duration(milliseconds: 100)),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: background,
          borderRadius: widget.borderRadius,
        ),
        child: content,
      );
      content = widget.borderRadius == BorderRadius.zero
          ? box
          : ClipRRect(borderRadius: widget.borderRadius, child: box);
    }
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: widget.onTap != null
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: Listener(
          onPointerDown: widget.onTap == null ? null : (_) => _setPressed(true),
          onPointerUp: widget.onTap == null ? null : (_) => _setPressed(false),
          onPointerCancel: widget.onTap == null
              ? null
              : (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
            child: content,
          ),
        ),
      ),
    );
  }
}
