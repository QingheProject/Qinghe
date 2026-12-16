import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/import/timetable_qr_codec.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/services/notifications/course_notifications.dart';

const _systemUiChannel = MethodChannel('dev.qinghe.qinghe_app/system_ui');

Future<void> _setStatusBarVisible(bool visible) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _systemUiChannel.invokeMethod<void>('setStatusBarVisible', visible);
  } on MissingPluginException {
    // 测试环境没有注册原生通道时忽略。
  } on PlatformException {
    // 原生侧不可用时保持当前状态。
  }
}

/// 扫描课表二维码并导入。
class QrScanPage extends StatefulWidget {
  const QrScanPage({
    super.key,
    this.scannerBuilder,
    this.galleryReader,
    this.torchToggler,
  });

  /// 仅测试时替换相机预览，参数用于回传识别到的二维码文本。
  final Widget Function(BuildContext context, ValueChanged<String> onDetected)?
  scannerBuilder;

  /// 仅测试时替换图库识别。
  final Future<String?> Function()? galleryReader;

  /// 仅测试时替换闪光灯开关。
  final Future<void> Function()? torchToggler;

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  final _picker = ImagePicker();
  MobileScannerController? _controller;
  bool _handling = false;
  bool _picking = false;
  bool _torchOn = false;

  bool get _cameraSupported => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => true,
    _ => false,
  };

  bool get _hasScanner => widget.scannerBuilder != null || _cameraSupported;

  @override
  void initState() {
    super.initState();
    unawaited(_setStatusBarVisible(false));
    if (widget.scannerBuilder == null && _cameraSupported) {
      _controller = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_setStatusBarVisible(true));
    final controller = _controller;
    if (controller != null) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      if (raw.startsWith(TimetableQrCodec.prefix)) {
        unawaited(_handleRaw(raw));
        return;
      }
    }
  }

  Future<void> _handleRaw(String raw) async {
    if (_handling || !mounted) return;
    setState(() => _handling = true);
    final controller = _controller;
    if (controller != null) {
      try {
        await controller.stop();
      } on Object {
        // 相机未启动或页面已离开时无需处理。
      }
    }
    if (!context.mounted) return;

    final repository = Get.find<LocalTimetableRepository>();
    final TimetableQrImportPlan plan;
    try {
      plan = planTimetableQrImport(raw, base: repository.active);
    } on FormatException catch (error) {
      if (!mounted) return;
      await showAppToast(context, error.message);
      await _resumeScanning();
      return;
    } on Object {
      if (!mounted) return;
      await showAppToast(context, '二维码内容无法识别。');
      await _resumeScanning();
      return;
    }

    if (!mounted) return;
    final confirmed = await showAppSheet<bool>(
      context: context,
      builder: (_) => _QrImportSheet(plan: plan),
    );
    if (!mounted) return;
    if (confirmed != true) {
      await _resumeScanning();
      return;
    }

    try {
      await repository.save(
        plan.preview,
        exams: plan.data.exams.isEmpty ? null : plan.data.exams,
      );
      if (Get.isRegistered<CourseNotifications>()) {
        await Get.find<CourseNotifications>().sync();
      }
      if (!mounted) return;
      await showAppToast(context, '课表已导入');
      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        await _resumeScanning();
      }
    } on FormatException catch (error) {
      if (mounted) await showAppToast(context, error.message);
      await _resumeScanning();
    } on Object {
      if (mounted) await showAppToast(context, '导入失败，请重试。');
      await _resumeScanning();
    }
  }

  Future<void> _resumeScanning() async {
    if (!mounted) return;
    setState(() => _handling = false);
    final controller = _controller;
    if (controller == null) return;
    try {
      if (!controller.value.isRunning) await controller.start();
    } on Object {
      // 权限被拒绝或设备无相机时，页面会显示 camera 错误提示。
    }
  }

  Future<void> _toggleTorch() async {
    if (_handling) return;
    final override = widget.torchToggler;
    if (override != null) {
      await override();
      if (mounted) setState(() => _torchOn = !_torchOn);
      return;
    }
    final controller = _controller;
    if (controller == null || !controller.value.isRunning) return;
    try {
      await controller.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } on Object {
      if (mounted) await showAppToast(context, '无法打开闪光灯。');
    }
  }

  Future<void> _pickFromGallery() async {
    if (_picking || _handling) return;
    setState(() => _picking = true);
    String? raw;
    try {
      final override = widget.galleryReader;
      if (override != null) {
        raw = await override();
      } else {
        final picked = await _picker.pickImage(source: ImageSource.gallery);
        if (picked == null) return;
        final capture = await _controller?.analyzeImage(
          picked.path,
          formats: const [BarcodeFormat.qrCode],
        );
        raw = _firstQr(capture);
      }
    } on Object {
      if (!mounted) return;
      await showAppToast(context, '无法读取图库中的图片，请重试。');
      return;
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    if (!mounted) return;
    if (raw == null) {
      await showAppToast(context, '没有从图片中识别到二维码。');
      return;
    }
    if (!raw.startsWith(TimetableQrCodec.prefix)) {
      await showAppToast(context, '这不是青禾课表二维码。');
      return;
    }
    await _handleRaw(raw);
  }

  String? _firstQr(BarcodeCapture? capture) {
    if (capture == null) return null;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.startsWith(TimetableQrCodec.prefix)) return raw;
    }
    return capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasScanner) {
      return Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              const AppPageContent(
                child: Padding(
                  padding: EdgeInsets.only(top: 56),
                  child: AppEmptyState(
                    icon: AppIcons.qrCode,
                    title: '当前平台暂不支持扫码',
                    message: '请在手机端使用首页右上角的扫码入口导入课表。',
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpace.md,
                    left: AppSpace.sm,
                  ),
                  child: _QrBackButton(
                    onTap: () => Navigator.of(context).maybePop(),
                    dark: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final scanner = widget.scannerBuilder;
    final preview = scanner != null
        ? scanner(context, (raw) => unawaited(_handleRaw(raw)))
        : MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => _CameraError(error: error),
          );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          preview,
          const Positioned.fill(child: _ScanOverlay()),
          Positioned(
            top: AppSpace.md,
            left: AppSpace.sm,
            child: _QrBackButton(onTap: () => Navigator.of(context).maybePop()),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  AppSpace.xl,
                  AppSpace.xl,
                  AppSpace.xl,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpace.xxl * 2,
                  runSpacing: AppSpace.sm,
                  children: [
                    _ScanAction(
                      key: const ValueKey('qr-scan-torch'),
                      icon: AppIcons.flash,
                      tooltip: _torchOn ? '关闭闪光灯' : '打开闪光灯',
                      active: _torchOn,
                      onTap: _handling ? null : _toggleTorch,
                    ),
                    _ScanAction(
                      key: const ValueKey('qr-scan-gallery'),
                      icon: AppIcons.gallery,
                      tooltip: _picking ? '识别中…' : '从图库选择',
                      onTap: _handling || _picking ? null : _pickFromGallery,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanAction extends StatelessWidget {
  const _ScanAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        semanticLabel: tooltip,
        borderRadius: BorderRadius.circular(26),
        color: active ? Colors.white : Colors.black.withValues(alpha: 0.5),
        pressedColor: Colors.white.withValues(alpha: 0.3),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(
            icon,
            size: 22,
            color: active ? Colors.black : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _QrBackButton extends StatelessWidget {
  const _QrBackButton({required this.onTap, this.dark = true});

  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: '返回',
      child: Pressable(
        key: const ValueKey('qr-scan-back'),
        onTap: onTap,
        semanticLabel: '返回',
        borderRadius: BorderRadius.circular(18),
        color: dark ? Colors.black.withValues(alpha: 0.5) : colors.surfaceMuted,
        pressedColor: dark
            ? Colors.white.withValues(alpha: 0.25)
            : context.buttonSurface,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            AppIcons.arrowBack,
            size: 18,
            color: dark ? Colors.white : colors.ink,
          ),
        ),
      ),
    );
  }
}

/// 取景框、暗角与上下往返的扫描线。
class _ScanOverlay extends StatefulWidget {
  const _ScanOverlay();

  @override
  State<_ScanOverlay> createState() => _ScanOverlayState();
}

class _ScanOverlayState extends State<_ScanOverlay>
    with SingleTickerProviderStateMixin {
  static const _frameSize = 236.0;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.accent;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final center = Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight * 0.42,
          );
          final window = Rect.fromCenter(
            center: center,
            width: _frameSize,
            height: _frameSize,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _ScanScrimPainter(window)),
              ),
              Positioned.fromRect(
                rect: window,
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final progress = Curves.easeInOut.transform(
                        _controller.value,
                      );
                      final top = progress * (_frameSize - 3);
                      final trailHeight = math.min(64.0, top);
                      return Stack(
                        children: [
                          if (trailHeight > 0)
                            Positioned(
                              key: const ValueKey('qr-scan-trail'),
                              left: 0,
                              right: 0,
                              top: top - trailHeight,
                              height: trailHeight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      accent.withValues(alpha: 0),
                                      accent.withValues(alpha: 0.16),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            left: 12,
                            right: 12,
                            top: top,
                            child: Container(
                              key: const ValueKey('qr-scan-line'),
                              height: 2.5,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: 0),
                                    accent,
                                    accent.withValues(alpha: 0),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.75),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: window,
                child: const CustomPaint(painter: _ScanFramePainter()),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: math.min(
                  window.bottom + AppSpace.lg,
                  constraints.maxHeight - 80,
                ),
                child: const Text(
                  '将课表二维码放入框内',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScanScrimPainter extends CustomPainter {
  const _ScanScrimPainter(this.window);

  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..fillType = PathFillType.evenOdd;
    path.addRect(Offset.zero & size);
    path.addRect(window);
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _ScanScrimPainter oldDelegate) =>
      oldDelegate.window != window;
}

class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.32);
    canvas.drawRect(rect.deflate(0.5), border);

    const inset = 3.0;
    const length = 26.0;
    final corner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    final path = Path()
      ..moveTo(inset, inset + length)
      ..lineTo(inset, inset)
      ..lineTo(inset + length, inset)
      ..moveTo(size.width - inset, inset + length)
      ..lineTo(size.width - inset, inset)
      ..lineTo(size.width - inset - length, inset)
      ..moveTo(inset, size.height - inset - length)
      ..lineTo(inset, size.height - inset)
      ..lineTo(inset + length, size.height - inset)
      ..moveTo(size.width - inset, size.height - inset - length)
      ..lineTo(size.width - inset, size.height - inset)
      ..lineTo(size.width - inset - length, size.height - inset);
    canvas.drawPath(path, corner);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) => false;
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.camera, color: Colors.white70, size: 38),
            const SizedBox(height: AppSpace.md),
            Text(
              denied ? '需要相机权限才能扫码' : '相机暂时无法使用',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            const Text(
              '也可以点击下方「从图库选择」读取二维码图片',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _QrImportSheet extends StatelessWidget {
  const _QrImportSheet({required this.plan});

  final TimetableQrImportPlan plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final data = plan.data;
    final preview = plan.preview;
    final conflicts = preview.conflictCount;
    return AppSheet(
      title: '导入课表二维码',
      subtitle: '确认后会合并到当前课表。',
      actions: [
        AppBarActionButton(
          key: const ValueKey('qr-import-confirm'),
          label: '导入',
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
      children: [
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(data.config.name, style: text.titleMedium),
              const SizedBox(height: AppSpace.xs),
              Text(
                '${data.table.rules.length} 条安排 · ${data.exams.length} 场考试',
                style: text.bodySmall?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AppSpace.md),
              _SummaryRow(label: '新增安排', value: '${preview.added.length} 条'),
              const SizedBox(height: AppSpace.xs),
              _SummaryRow(label: '更新安排', value: '${preview.updated.length} 条'),
              if (conflicts > 0) ...[
                const SizedBox(height: AppSpace.xs),
                _SummaryRow(label: '时间冲突', value: '$conflicts 处'),
              ],
            ],
          ),
        ),
        if (conflicts > 0) ...[
          const SizedBox(height: AppSpace.md),
          Text(
            '有 $conflicts 处时间冲突，导入后请到课表检查重叠课程。',
            style: text.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
          ),
        ),
        Text(value, style: text.bodyMedium),
      ],
    );
  }
}
