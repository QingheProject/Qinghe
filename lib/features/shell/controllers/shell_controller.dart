import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';

class ShellController extends GetxController {
  static const _navigation = MethodChannel('dev.qinghe.qinghe_app/navigation');

  /// 底栏中待办页的下标。
  static const todoSection = 2;

  final currentIndex = 0.obs;

  /// 三个主页面左右排列，可直接滑动切换。
  late final PageController pageController = PageController(
    onAttach: (_) => pageController.jumpToPage(currentIndex.value),
  );
  Object? _activeSelection;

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
    await selectSection(index, animate: false);
  }

  /// 切换目标时中断当前横移动画，以最近一次选择为准。
  Future<void> selectSection(int index, {bool animate = true}) async {
    if (animate && currentIndex.value == index) return;
    currentIndex.value = index;
    if (!pageController.hasClients) return;
    if (!animate) {
      _activeSelection = null;
      pageController.jumpToPage(index);
      return;
    }

    final selection = Object();
    _activeSelection = selection;
    try {
      await pageController.animateToPage(
        index,
        duration: AppMotion.medium,
        curve: AppMotion.emphasized,
      );
    } finally {
      if (identical(_activeSelection, selection)) {
        _activeSelection = null;
        // 用户手势也能中断横移，选中项以此时可见的页面为准。
        final page = pageController.hasClients ? pageController.page : null;
        if (page != null) currentIndex.value = page.round();
      }
    }
  }

  /// 左右滑动越过一半时同步选中项。
  void onPageChanged(int index) {
    if (_activeSelection == null) currentIndex.value = index;
  }

  @override
  void onClose() {
    if (_usesNativeNavigation) _navigation.setMethodCallHandler(null);
    pageController.dispose();
    super.onClose();
  }
}
