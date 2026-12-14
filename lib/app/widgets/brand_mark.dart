import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';

/// 白底课表标志。传入 [progress] 时依次显现节次刻度和课程块。
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 48, this.progress, super.key});

  final double size;
  final Animation<double>? progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: '青禾',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _BrandMarkPainter(
            progress: progress ?? kAlwaysCompleteAnimation,
          ),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({required this.progress}) : super(repaint: progress);

  final Animation<double> progress;

  static final _tile = RRect.fromLTRBR(
    0,
    0,
    100,
    100,
    const Radius.circular(23),
  );
  static const _accent = Color(0xFF54866C);
  static const _blocks = [
    (Rect.fromLTRB(33, 39, 43, 55), Color(0xFFBDD8C5), 2.5),
    (Rect.fromLTRB(47, 43, 58, 70.5), _accent, 3.0),
    (Rect.fromLTRB(62, 39, 73, 46), Color(0xFFA8C5B4), 2.0),
    (Rect.fromLTRB(62, 56, 73, 65), Color(0xFFD1E4D7), 2.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final tile = AppMotion.interval(t, 0, 0.24);
    final guides = AppMotion.interval(t, 0.14, 0.52);
    final scale = size.shortestSide / 100;

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale * (0.92 + 0.08 * tile))
      ..translate(-50, -50)
      ..drawRRect(_tile, Paint()..color = Colors.white.withValues(alpha: tile))
      ..drawRRect(
        _tile.deflate(1),
        Paint()
          ..color = const Color(0xFFE3ECE5).withValues(alpha: tile)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

    final guide = Paint()
      ..color = const Color(0xFFE0EAE3).withValues(alpha: guides)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final y in [36.75, 47.75, 58.75, 69.75]) {
      canvas.drawLine(Offset(32, y), Offset(32 + 42 * guides, y), guide);
    }
    for (final y in [41.0, 52.0, 63.0]) {
      canvas.drawRRect(
        RRect.fromLTRBR(25, y, 28, y + 2.5, const Radius.circular(1.25)),
        Paint()..color = const Color(0xFF9EBAA9).withValues(alpha: guides),
      );
    }
    for (final x in [34.0, 48.0, 62.0]) {
      final color = x == 48 ? _accent : const Color(0xFFA8C5B4);
      canvas.drawRRect(
        RRect.fromLTRBR(x, 29, x + 9, 32, const Radius.circular(1.5)),
        Paint()..color = color.withValues(alpha: guides),
      );
    }

    for (final (index, (rect, color, radius)) in _blocks.indexed) {
      final begin = 0.35 + index * 0.10;
      final fill = AppMotion.interval(t, begin, begin + 0.32);
      final bounds = Rect.fromLTRB(
        rect.left,
        rect.top + rect.height * (1 - fill) * 0.20,
        rect.right,
        rect.bottom,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, Radius.circular(radius)),
        Paint()..color = color.withValues(alpha: fill),
      );
    }
    final detail = AppMotion.interval(t, 0.68, 0.9);
    canvas
      ..drawRRect(
        RRect.fromLTRBR(50, 47, 55, 48.5, const Radius.circular(0.75)),
        Paint()..color = const Color(0xFFE5F1E8).withValues(alpha: detail),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
