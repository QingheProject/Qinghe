import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';

/// 根据裁剪视口、原图尺寸与缩放平移变换，计算需要保留的原图区域。
Rect profileCropSourceRect({
  required Size viewport,
  required Size image,
  required Matrix4 transform,
}) {
  final baseScale = math.max(
    viewport.width / image.width,
    viewport.height / image.height,
  );
  final displayedWidth = image.width * baseScale;
  final displayedHeight = image.height * baseScale;
  final offsetX = (viewport.width - displayedWidth) / 2;
  final offsetY = (viewport.height - displayedHeight) / 2;
  final storage = transform.storage;
  final scaleX = storage[0];
  final scaleY = storage[5];
  final translateX = storage[12];
  final translateY = storage[13];
  double sourceX(double viewportX) {
    final childX = (viewportX - translateX) / scaleX;
    return ((childX - offsetX) / baseScale).clamp(0.0, image.width).toDouble();
  }

  double sourceY(double viewportY) {
    final childY = (viewportY - translateY) / scaleY;
    return ((childY - offsetY) / baseScale).clamp(0.0, image.height).toDouble();
  }

  final left = sourceX(0);
  final right = sourceX(viewport.width);
  final top = sourceY(0);
  final bottom = sourceY(viewport.height);
  return Rect.fromLTRB(
    left,
    top,
    math.max(left + 1, right),
    math.max(top + 1, bottom),
  );
}

/// 裁剪图库头像或背景图的页面。
class ProfileCropPage extends StatefulWidget {
  const ProfileCropPage({
    required this.imagePath,
    required this.title,
    required this.aspectRatio,
    this.outputWidth = 1024,
    super.key,
  });

  final String imagePath;
  final String title;
  final double aspectRatio;
  final int outputWidth;

  @override
  State<ProfileCropPage> createState() => _ProfileCropPageState();
}

class _ProfileCropPageState extends State<ProfileCropPage> {
  final _controller = TransformationController();
  Size _viewport = Size.zero;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _renderCropped();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/'
        'profile_crop_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      Navigator.of(context).pop(file.path);
    } on Exception {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppToast(context, '裁剪失败，请重试。');
    }
  }

  Future<Uint8List> _renderCropped() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final source = profileCropSourceRect(
        viewport: _viewport,
        image: Size(image.width.toDouble(), image.height.toDouble()),
        transform: _controller.value,
      );
      final outputWidth = widget.outputWidth;
      final outputHeight = math.max(
        1,
        (outputWidth / widget.aspectRatio).round(),
      );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        image,
        source,
        Rect.fromLTWH(0, 0, outputWidth.toDouble(), outputHeight.toDouble()),
        Paint()
          ..isAntiAlias = true
          ..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final cropped = await picture.toImage(outputWidth, outputHeight);
      final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      cropped.dispose();
      if (data == null) {
        throw StateError('无法生成裁剪后的图片。');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return AppFormPage(
      title: widget.title,
      actions: [
        AppBarActionButton(
          key: const ValueKey('profile-crop-confirm'),
          label: _busy ? '正在裁剪…' : '使用这张图片',
          onPressed: _busy ? null : _confirm,
        ),
      ],
      children: [
        Text(
          '拖动图片或双指缩放，调整裁剪范围。',
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.lg),
        AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _viewport = Size(constraints.maxWidth, constraints.maxHeight);
              return ClipRRect(
                key: const ValueKey('profile-crop-frame'),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    InteractiveViewer(
                      transformationController: _controller,
                      minScale: 1,
                      maxScale: 4,
                      boundaryMargin: EdgeInsets.zero,
                      clipBehavior: Clip.hardEdge,
                      child: Image.file(
                        File(widget.imagePath),
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: colors.surfaceMuted,
                          child: Center(
                            child: Icon(
                              AppIcons.error,
                              color: colors.inkMuted,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _CropOverlayPainter(
                          borderColor: Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
          '裁剪结果会在保存个人信息时一并保存。',
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({required this.borderColor});

  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.lg)),
      border,
    );
    final grid = Paint()
      ..color = borderColor.withValues(alpha: 0.36)
      ..strokeWidth = 1;
    for (final fraction in [1 / 3, 2 / 3]) {
      canvas.drawLine(
        Offset(size.width * fraction, 0),
        Offset(size.width * fraction, size.height),
        grid,
      );
      canvas.drawLine(
        Offset(0, size.height * fraction),
        Offset(size.width, size.height * fraction),
        grid,
      );
    }
  }

  @override
  bool shouldRepaint(_CropOverlayPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}
