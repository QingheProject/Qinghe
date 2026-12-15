import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/app_binding.dart';
import 'package:qinghe_app/app/routes/app_pages.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_theme.dart';
import 'package:qinghe_app/app/widgets/desktop_window_frame.dart';

class QingheApp extends StatefulWidget {
  const QingheApp({super.key});

  @override
  State<QingheApp> createState() => _QingheAppState();
}

class _QingheAppState extends State<QingheApp> {
  late final AppearanceController _appearance;
  late final AppBinding _binding;

  @override
  void initState() {
    super.initState();
    _appearance = AppearanceController();
    _binding = AppBinding(_appearance);
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: '青禾',
      debugShowCheckedModeBanner: false,
      // 根 MaterialApp 使用固定主题，真正的明暗切换由 builder 里的 Theme 承担，
      // 避免触发 MaterialApp 自带的 200ms 全局主题补间，造成切换掉帧。
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      initialBinding: _binding,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.routes,
      builder: (context, child) {
        return Obx(() {
          final mode = _appearance.themeMode.value;
          final tone = _appearance.accentTone.value;
          final platformDark =
              MediaQuery.platformBrightnessOf(context) == Brightness.dark;
          final dark = switch (mode) {
            AppearanceThemeMode.dark => true,
            AppearanceThemeMode.light => false,
            AppearanceThemeMode.system => platformDark,
          };
          final theme = dark ? AppTheme.darkFor(tone) : AppTheme.lightFor(tone);
          final overlay = dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlay.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: theme.colorScheme.surface,
            ),
            child: Theme(
              data: theme,
              child: DesktopWindowFrame(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        });
      },
    );
  }
}
