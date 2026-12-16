import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';

/// 带删除线动画的文本：完成时删除线从左到右划过，取消完成时再收回。
class StrikeText extends StatelessWidget {
  const StrikeText(
    this.text, {
    required this.style,
    required this.struck,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
    this.strikeColor,
    this.duration = const Duration(milliseconds: 260),
    super.key,
  });

  final String text;
  final TextStyle? style;
  final bool struck;
  final int? maxLines;
  final TextOverflow overflow;

  /// 删除线颜色，默认取文本颜色。
  final Color? strikeColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(style);
    final color = strikeColor ?? baseStyle.color ?? const Color(0xFF000000);
    final fontSize = baseStyle.fontSize ?? 14;
    final strokeWidth = (fontSize * 0.08).clamp(1.0, 2.4);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter =
            TextPainter(
              text: TextSpan(text: text, style: baseStyle),
              maxLines: maxLines,
              ellipsis: maxLines == null ? null : '\u2026',
              textDirection: direction,
              textScaler: scaler,
            )..layout(
              maxWidth: constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : double.infinity,
            );
        final lines = painter.computeLineMetrics();
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: struck ? 1 : 0),
          duration: AppMotion.of(context, duration),
          curve: AppMotion.emphasized,
          builder: (context, progress, child) => CustomPaint(
            foregroundPainter: progress <= 0.001
                ? null
                : _StrikePainter(
                    lines: lines,
                    progress: progress,
                    color: color,
                    strokeWidth: strokeWidth,
                  ),
            child: child,
          ),
          child: Text(
            text,
            style: style,
            maxLines: maxLines,
            overflow: overflow,
          ),
        );
      },
    );
  }
}

class _StrikePainter extends CustomPainter {
  const _StrikePainter({
    required this.lines,
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final List<LineMetrics> lines;
  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    for (final line in lines) {
      // 删除线放在字母中部略偏下的位置，接近系统 lineThrough 的观感。
      final y = line.baseline - line.ascent * 0.32;
      final end = line.width * progress.clamp(0.0, 1.0);
      if (end <= 0) continue;
      canvas.drawLine(Offset(0, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(_StrikePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.lines != lines;
}
