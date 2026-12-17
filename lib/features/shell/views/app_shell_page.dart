import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/features/home/views/home_page.dart';
import 'package:qinghe_app/features/profile/views/profile_page.dart';
import 'package:qinghe_app/features/profile/widgets/profile_cover.dart';
import 'package:qinghe_app/features/schedule/views/schedule_page.dart';
import 'package:qinghe_app/features/shell/controllers/shell_controller.dart';
import 'package:qinghe_app/features/shell/widgets/app_navigation.dart';
import 'package:qinghe_app/features/todo/views/todo_page.dart';

class AppShellPage extends GetView<ShellController> {
  const AppShellPage({super.key});

  static const _pages = <Widget>[
    HomePage(),
    SchedulePage(),
    TodoPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceController>();
    return ProfileCoverPrecache(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useSideNavigation = constraints.maxWidth >= 900;

          return Obx(() {
            final index = controller.currentIndex.value;

            return Scaffold(
              backgroundColor: context.colors.canvas,
              extendBody: !useSideNavigation,
              // 键盘只影响当前输入页，不让整页 PageView 与底栏随键盘每帧重排。
              resizeToAvoidBottomInset: false,
              body: Row(
                children: [
                  // 保持子组件位置固定，切换宽窄布局时页面状态不会重建。
                  if (useSideNavigation)
                    AppSideRail(
                      selectedIndex: index,
                      onSelected: (value) => controller.selectSection(
                        value,
                        animate: !AppMotion.reduced(context),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Expanded(
                    child: _TabSwitchTransition(
                      controller: controller,
                      child: PageView(
                        controller: controller.pageController,
                        // 页面只通过导航切换，避免与课表左右滑动等手势冲突。
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: controller.onPageChanged,
                        children: [
                          for (final page in _pages) _KeepAlive(child: page),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: useSideNavigation
                  ? null
                  : AppTabBar(
                      style: appearance.bottomBarStyle.value,
                      motion: appearance.bottomBarMotion.value,
                      selectedIndex: index,
                      onSelected: (value) => controller.selectSection(
                        value,
                        animate: !AppMotion.reduced(context),
                      ),
                    ),
            );
          });
        },
      ),
    );
  }
}

/// 底栏切换时的入场动画：新页面淡入并轻轻上浮，不做横向滑动。
class _TabSwitchTransition extends StatefulWidget {
  const _TabSwitchTransition({required this.controller, required this.child});

  final ShellController controller;
  final Widget child;

  @override
  State<_TabSwitchTransition> createState() => _TabSwitchTransitionState();
}

class _TabSwitchTransitionState extends State<_TabSwitchTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: 1,
  );
  late final Animation<double> _opacity = _animation
      .drive(CurveTween(curve: AppMotion.emphasized))
      .drive(Tween(begin: 0.4, end: 1));
  late final Animation<Offset> _offset = _animation
      .drive(CurveTween(curve: AppMotion.emphasized))
      .drive(Tween(begin: const Offset(0, 0.015), end: Offset.zero));
  late final Worker _worker;

  @override
  void initState() {
    super.initState();
    _worker = ever(widget.controller.switchTick, (_) {
      if (AppMotion.reduced(context)) return;
      _animation.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _worker.dispose();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

/// 让滑出视口的页面保留状态，避免返回时重新播放进场动画。
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
