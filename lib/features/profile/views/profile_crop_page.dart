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

/// 计算原图里被选中的那块区域。
///
/// [imageRect] 是整张图在当前区域里按 contain 摆放后的位置，[selection] 是选择框。
Rect cropSourceRect({
  required Rect imageRect,
  required Rect selection,
  required Size imageSize,
}) {
  final scaleX = imageSize.width / imageRect.width;
  final scaleY = imageSize.height / imageRect.height;
  final left = ((selection.left - imageRect.left) * scaleX)
      .clamp(0.0, imageSize.width)
      .toDouble();
  final top = ((selection.top - imageRect.top) * scaleY)
      .clamp(0.0, imageSize.height)
      .toDouble();
  final width = (selection.width * scaleX)
      .clamp(1.0, math.max(1.0, imageSize.width - left))
      .toDouble();
  final height = (selection.height * scaleY)
      .clamp(1.0, math.max(1.0, imageSize.height - top))
      .toDouble();
  return Rect.fromLTWH(left, top, width, height);
}

/// 裁剪图库头像或背景图的页面。
///
/// 整张图片按比例完整显示在区域里，上面盖一个选择框：单指拖动移动、
/// 双指缩放调整大小，确认时按选择框裁出原图的一部分。
/// 头像用圆形框，裁出来的图片也是圆形（圆外透明）。
class ProfileCropPage extends StatefulWidget {
  const ProfileCropPage({
    required this.imagePath,
    required this.title,
    required this.aspectRatio,
    this.outputWidth = 1024,
    this.circle = false,
    super.key,
  });

  final String imagePath;
  final String title;
  final double aspectRatio;
  final int outputWidth;

  /// 是否按圆形裁剪（头像）。
  final bool circle;

  @override
  State<ProfileCropPage> createState() => _ProfileCropPageState();
}

class _ProfileCropPageState extends State<ProfileCropPage> {
  /// 放整张图的区域比例，让竖图、横图都能完整露出来。
  static const _areaAspect = 4 / 3;

  bool _busy = false;
  bool _loadFailed = false;
  Size _imageSize = Size.zero;
  Rect _imageRect = Rect.zero;
  Rect? _selection;

  Rect? _dragStart;
  Offset? _focalStart;
  Object? _layoutKey;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
  }

  Future<void> _loadImageSize() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      if (!mounted) return;
      setState(() => _imageSize = size);
    } on Exception {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  /// 整张图按 contain 放进区域里的实际位置。
  Rect _containRect(Size area, Size image) {
    final imageAspect = image.width / image.height;
    final areaAspect = area.width / area.height;
    double width;
    double height;
    if (imageAspect > areaAspect) {
      width = area.width;
      height = width / imageAspect;
    } else {
      height = area.height;
      width = height * imageAspect;
    }
    return Rect.fromLTWH(
      (area.width - width) / 2,
      (area.height - height) / 2,
      width,
      height,
    );
  }

  Rect _defaultSelection(Rect imageRect) {
    final aspect = widget.aspectRatio;
    var width = imageRect.width;
    var height = width / aspect;
    if (height > imageRect.height) {
      height = imageRect.height;
      width = height * aspect;
    }
    return Rect.fromCenter(
      center: imageRect.center,
      width: width,
      height: height,
    );
  }

  void _updateLayout(Size area) {
    final key = (area, _imageSize, widget.aspectRatio);
    if (_layoutKey == key) return;
    _layoutKey = key;
    if (_imageSize.isEmpty) return;
    final imageRect = _containRect(area, _imageSize);
    _imageRect = imageRect;
    _selection = _defaultSelection(imageRect);
  }

  /// 把选择框夹在整张图片里，并保持目标宽高比。
  Rect _clamp(Rect selection) {
    final image = _imageRect;
    final aspect = widget.aspectRatio;
    final maxWidth = math.min(image.width, image.height * aspect);
    final minWidth = math.min(maxWidth, 64.0);
    var width = selection.width.clamp(minWidth, maxWidth);
    var height = width / aspect;
    if (height > image.height) {
      height = image.height;
      width = height * aspect;
    }
    final left = selection.left.clamp(image.left, image.right - width);
    final top = selection.top.clamp(image.top, image.bottom - height);
    return Rect.fromLTWH(left, top, width, height);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _dragStart = _selection;
    _focalStart = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final base = _dragStart;
    final focal = _focalStart;
    if (base == null || focal == null) return;
    Rect next;
    if (details.pointerCount > 1) {
      final aspect = widget.aspectRatio;
      final image = _imageRect;
      final maxWidth = math.min(image.width, image.height * aspect);
      final minWidth = math.min(maxWidth, 64.0);
      final width = (base.width * details.scale).clamp(minWidth, maxWidth);
      final height = width / aspect;
      // 以双指中心为锚点缩放。
      final ratioX = width / base.width;
      final ratioY = height / base.height;
      final left = focal.dx - (focal.dx - base.left) * ratioX;
      final top = focal.dy - (focal.dy - base.top) * ratioY;
      next = Rect.fromLTWH(left, top, width, height);
    } else {
      next = base.shift(details.localFocalPoint - focal);
    }
    final clamped = _clamp(next);
    if (clamped == _selection) return;
    setState(() => _selection = clamped);
  }

  Future<void> _confirm() async {
    if (_busy || _selection == null) return;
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
    final selection = _selection;
    if (selection == null) throw StateError('还没有选好裁剪区域。');
    final bytes = await File(widget.imagePath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final imageSize = Size(image.width.toDouble(), image.height.toDouble());
      final source = cropSourceRect(
        imageRect: _imageRect,
        selection: selection,
        imageSize: imageSize,
      );
      final outputWidth = widget.outputWidth;
      final outputHeight = math.max(
        1,
        (outputWidth / widget.aspectRatio).round(),
      );
      final outputSize = Size(outputWidth.toDouble(), outputHeight.toDouble());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      if (widget.circle) {
        canvas.clipPath(Path()..addOval(Offset.zero & outputSize));
      }
      canvas.drawImageRect(
        image,
        source,
        Offset.zero & outputSize,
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
    final shape = widget.circle ? '圆形框' : '选择框';
    final ready = _selection != null && !_loadFailed;

    return AppFormPage(
      title: widget.title,
      actions: [
        AppBarActionButton(
          key: const ValueKey('profile-crop-confirm'),
          label: _busy ? '正在裁剪…' : '使用这张图片',
          onPressed: _busy || !ready ? null : _confirm,
        ),
      ],
      children: [
        Text(
          '整张图片都可以看到，拖动$shape选位置，双指缩放调整大小。',
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.lg),
        AspectRatio(
          aspectRatio: _areaAspect,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _updateLayout(Size(constraints.maxWidth, constraints.maxHeight));
              final selection = _selection;
              return ClipRRect(
                key: const ValueKey('profile-crop-frame'),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: selection == null ? null : _onScaleStart,
                  onScaleUpdate: selection == null ? null : _onScaleUpdate,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fromRect(
                        rect: _imageRect,
                        child: Image.file(
                          File(widget.imagePath),
                          fit: BoxFit.fill,
                          gaplessPlayback: true,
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
                      if (selection != null)
                        IgnorePointer(
                          child: CustomPaint(
                            key: const ValueKey('profile-crop-selection'),
                            painter: _CropPainter(
                              selection: selection,
                              circle: widget.circle,
                              borderColor: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                    ],
                  ),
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

/// 选中的区域外面压暗，里面画出边框（头像画圆、背景画圆角框加九宫格）。
class _CropPainter extends CustomPainter {
  const _CropPainter({
    required this.selection,
    required this.circle,
    required this.borderColor,
  });

  final Rect selection;
  final bool circle;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Path()..addRect(Offset.zero & size);
    final hole = Path();
    if (circle) {
      hole.addOval(selection);
    } else {
      hole.addRRect(
        RRect.fromRectAndRadius(selection, const Radius.circular(AppRadius.lg)),
      );
    }
    final overlay = Path.combine(PathOperation.difference, area, hole);
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: 0.52),
    );
    final border = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (circle) {
      canvas.drawOval(selection, border);
      return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(selection, const Radius.circular(AppRadius.lg)),
      border,
    );
    final grid = Paint()
      ..color = borderColor.withValues(alpha: 0.36)
      ..strokeWidth = 1;
    for (final fraction in [1 / 3, 2 / 3]) {
      final x = selection.left + selection.width * fraction;
      final y = selection.top + selection.height * fraction;
      canvas.drawLine(
        Offset(x, selection.top),
        Offset(x, selection.bottom),
        grid,
      );
      canvas.drawLine(
        Offset(selection.left, y),
        Offset(selection.right, y),
        grid,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPainter oldDelegate) =>
      oldDelegate.selection != selection ||
      oldDelegate.circle != circle ||
      oldDelegate.borderColor != borderColor;
}
