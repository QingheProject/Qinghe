import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';

class ShellController extends GetxController {
  static const _navigation = MethodChannel('dev.qinghe.qinghe_app/navigation');

  /// 底栏中待办页的下标。
  static const todoSection = 2;

  final currentIndex = 0.obs;

  /// 三个主页面左右排列，可直接滑动切换。
  late final PageController pageController = PageController(
    onAttach: (_) => pageController.jumpToPage(currentIndex.value),
  );

  bool get _usesNativeNavigation =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void onReady() {
    super.onReady();
    if (!_usesNativeNavigation) return;
    _navigation.setMethodCallHandler((call) async {
      if (call.method == 'openRequested') await _openPendingSection();
    });
    unawaited(_openPendingSection());
  }

  Future<void> _openPendingSection() async {
    final String? section;
    try {
      section = await _navigation.invokeMethod<String>('takePendingSection');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
    if (isClosed) return;
    final index = switch (section) {
      'today' => 0,
      'schedule' => 1,
      'todo' => todoSection,
      _ => null,
    };
    if (index == null) return;
    Get.until(
      (route) => route.settings.name == AppRoutes.shell || route.isFirst,
    );
    await selectSection(index);
  }

  /// 切换目标页面；导航栏切换不播放横向移动动画。
  Future<void> selectSection(int index) async {
    if (currentIndex.value == index) return;
    currentIndex.value = index;
    if (!pageController.hasClients) return;
    pageController.jumpToPage(index);
  }

  /// 左右滑动越过一半时同步选中项。
  void onPageChanged(int index) {
    currentIndex.value = index;
  }

  @override
  void onClose() {
    if (_usesNativeNavigation) _navigation.setMethodCallHandler(null);
    pageController.dispose();
    super.onClose();
  }
}
