import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';

abstract final class AppTheme {
  static final _cache = <(AppAccentTone, Brightness), ThemeData>{};

  static final light = lightFor(AppAccentTone.qinghe);
  static final dark = darkFor(AppAccentTone.qinghe);

  static ThemeData lightFor(AppAccentTone tone) => _cache.putIfAbsent((
    tone,
    Brightness.light,
  ), () => _build(AppColors.lightFor(tone), Brightness.light));

  static ThemeData darkFor(AppAccentTone tone) => _cache.putIfAbsent((
    tone,
    Brightness.dark,
  ), () => _build(AppColors.darkFor(tone), Brightness.dark));

  static ThemeData _build(AppColors colors, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.accent,
      onPrimary: colors.onAccent,
      secondary: colors.accent,
      onSecondary: colors.onAccent,
      error: const Color(0xFFC4453C),
      onError: const Color(0xFFFFFFFF),
      surface: colors.surface,
      onSurface: colors.ink,
    );
    final text = _textTheme(colors);
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
      borderSide: BorderSide.none,
    );
    final fieldErrorColor = brightness == Brightness.dark
        ? const Color(0xFFFF9D94)
        : scheme.error;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.canvas,
      canvasColor: colors.canvas,
      textTheme: text,
      iconTheme: IconThemeData(size: 20, color: colors.inkMuted),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const Icon(AppIcons.arrowBack),
        closeButtonIconBuilder: (context) => const Icon(AppIcons.close),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(size: 24, color: colors.ink),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.ink,
          textStyle: text.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
          ),
          enableFeedback: false,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: const ButtonStyle(enableFeedback: false),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.bodyMedium,
        subtitleTextStyle: text.bodySmall,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.accent
              : colors.surfaceMuted,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onAccent
              : colors.inkMuted,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.accent
              : colors.line,
        ),
        trackOutlineWidth: const WidgetStatePropertyAll(1),
        overlayColor: WidgetStatePropertyAll(
          colors.accent.withValues(alpha: 0.08),
        ),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        expansionAnimationStyle: AnimationStyle(
          duration: AppMotion.medium,
          reverseDuration: AppMotion.medium,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceMuted,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: fieldErrorColor),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: fieldErrorColor, width: 1.5),
        ),
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: colors.inkMuted),
        labelStyle: text.labelMedium,
        helperStyle: text.bodySmall,
        helperMaxLines: 2,
        errorStyle: text.bodySmall?.copyWith(color: fieldErrorColor),
        errorMaxLines: 3,
        suffixIconColor: colors.inkMuted,
      ),
      // 不使用 Material 的水波纹与按压高亮，交互反馈由组件自身承担。
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: colors.ink.withValues(alpha: 0.04),
      focusColor: colors.accent.withValues(alpha: 0.12),
      dividerTheme: DividerThemeData(
        color: colors.line,
        thickness: 1,
        space: 1,
      ),
      tooltipTheme: TooltipThemeData(
        enableFeedback: false,
        decoration: BoxDecoration(
          color: colors.ink,
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        textStyle: text.labelSmall?.copyWith(color: colors.canvas),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.ink,
        elevation: 0,
        contentTextStyle: text.bodyMedium?.copyWith(color: colors.canvas),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      // 确认类对话框与卡片同一套表面与圆角，避免默认的浅灰底。
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: colors.inkMuted),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          0,
          AppSpace.lg,
          AppSpace.md,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        constraints: const BoxConstraints(maxWidth: AppSpace.pageMaxWidth),
        // 遮罩始终是黑色：暗色主题里 ink 是近白色，直接用它会把遮罩变亮。
        modalBarrierColor: Colors.black.withValues(
          alpha: brightness == Brightness.dark ? 0.62 : 0.32,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      extensions: [colors],
    );
  }

  static TextTheme _textTheme(AppColors colors) {
    const base = TextStyle(
      fontFamilyFallback: [
        'PingFang SC',
        'Microsoft YaHei UI',
        'Microsoft YaHei',
        'Noto Sans CJK SC',
        'Source Han Sans SC',
      ],
      height: 1.35,
      leadingDistribution: TextLeadingDistribution.even,
    );

    return TextTheme(
      displaySmall: base.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.2,
        color: colors.ink,
      ),
      headlineSmall: base.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.25,
        color: colors.ink,
      ),
      titleLarge: base.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: colors.ink,
      ),
      titleMedium: base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      bodyLarge: base.copyWith(
        fontSize: 15.5,
        height: 1.6,
        color: colors.inkMuted,
      ),
      bodyMedium: base.copyWith(fontSize: 14.5, height: 1.5, color: colors.ink),
      bodySmall: base.copyWith(fontSize: 12.5, color: colors.inkMuted),
      labelLarge: base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      labelMedium: base.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: colors.inkMuted,
      ),
      labelSmall: base.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: colors.inkMuted,
      ),
    );
  }
}
