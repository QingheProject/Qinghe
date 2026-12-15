import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';

/// 顶栏右上角的文字操作，与个人信息页的「保存」保持同一套按压反馈。
class AppBarActionButton extends StatefulWidget {
  const AppBarActionButton({
    required this.label,
    required this.onPressed,
    this.foregroundColor,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? foregroundColor;

  @override
  State<AppBarActionButton> createState() => _AppBarActionButtonState();
}

class _AppBarActionButtonState extends State<AppBarActionButton> {
  bool _pressed = false;
  Timer? _pressTimer;
  Offset? _downPosition;

  bool get _enabled => widget.onPressed != null;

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
    final base = widget.foregroundColor ?? colors.accent;
    final color = !_enabled
        ? colors.inkFaint
        : _pressed
        ? base.withValues(alpha: 0.55)
        : base;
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
          onTap: widget.onPressed,
          onTapCancel: _cancelPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: AppMotion.of(
                      context,
                      const Duration(milliseconds: 200),
                    ),
                    style: (text.labelLarge ?? const TextStyle()).copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                    child: Text(widget.label, maxLines: 1),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
