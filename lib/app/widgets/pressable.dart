import 'dart:async';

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
  Timer? _pressTimer;
  Offset? _downPosition;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _schedulePress(PointerDownEvent event) {
    if (widget.onTap == null) return;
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
    final pressed = _pressed && widget.onTap != null;
    Widget content = widget.child;
    if (widget.color.a > 0 || widget.pressedColor != null) {
      // Colors.transparent 是黑色透明，直接插值会闪黑；
      // 透明底色时使用按压色的透明版本，只过渡透明度。
      final idleColor = widget.color.a == 0 && widget.pressedColor != null
          ? widget.pressedColor!.withValues(alpha: 0)
          : widget.color;
      final background = pressed
          ? (widget.pressedColor ?? widget.color)
          : idleColor;
      final box = TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: idleColor, end: background),
        duration: AppMotion.of(
          context,
          pressed
              ? const Duration(milliseconds: 200)
              : const Duration(milliseconds: 320),
        ),
        curve: Curves.easeOutCubic,
        builder: (context, color, child) => DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? background,
            borderRadius: widget.borderRadius,
          ),
          child: child,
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
          onPointerDown: widget.onTap == null ? null : _schedulePress,
          onPointerMove: widget.onTap == null ? null : _onPointerMove,
          onPointerUp: widget.onTap == null ? null : (_) => _cancelPress(),
          onPointerCancel: widget.onTap == null ? null : (_) => _cancelPress(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapCancel: widget.onTap == null ? null : _cancelPress,
            child: content,
          ),
        ),
      ),
    );
  }
}
