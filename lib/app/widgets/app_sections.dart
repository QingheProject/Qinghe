import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 页面大标题。
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    required this.title,
    this.titleKey,
    this.trailing,
    this.titleColor,
    super.key,
  });

  final String title;
  final Key? titleKey;
  final Widget? trailing;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              key: titleKey,
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(color: titleColor),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// 区块标题，右侧可放一个文字入口。
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: text.titleLarge),
            ),
          ),
          if (actionLabel != null)
            Pressable(
              onTap: onAction,
              borderRadius: BorderRadius.circular(AppRadius.xs),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: text.labelMedium?.copyWith(color: colors.accent),
                    ),
                    Icon(AppIcons.chevronRight, size: 18, color: colors.accent),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 表单、摘要和操作区共用的圆角表面。
class AppPanel extends StatelessWidget {
  const AppPanel({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: radius,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AppMetric extends StatelessWidget {
  const AppMetric({required this.label, required this.value, super.key});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: text.labelMedium),
          Text('$value', style: text.headlineSmall),
        ],
      ),
    );
  }
}

/// 说明性的空状态面板。
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, color: colors.accent),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message, style: text.bodySmall, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: AppSpace.xl), action!],
        ],
      ),
    );
  }
}

/// 带标题的列表分组：整组位于一块圆角底色上，行之间以细分隔线隔开。
class AppListGroup extends StatelessWidget {
  const AppListGroup({
    this.title,
    required this.children,
    this.dividerIndent = 52,
    super.key,
  });

  /// 分组小标题；为空时不占位，避免在已有标题的抽屉里重复。
  final String? title;
  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
            child: Text(title!, style: Theme.of(context).textTheme.labelMedium),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  if (index > 0)
                    Divider(height: 1, indent: dividerIndent, endIndent: 16),
                  children[index],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 列表行：图标、标题、可选副标题与尾部内容。
class AppListRow extends StatelessWidget {
  const AppListRow({
    this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    super.key,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      pressedColor: context.buttonSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: colors.inkMuted),
              const SizedBox(width: AppSpace.lg),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) Text(subtitle!, style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            trailing ?? Icon(AppIcons.chevronRight, color: colors.inkFaint),
          ],
        ),
      ),
    );
  }
}

const _toastChannel = MethodChannel('dev.qinghe.qinghe_app/toast');

/// 轻量提示：Android 使用系统原生 Toast，其他平台使用 Flutter 提示。
Future<void> showAppToast(BuildContext context, String message) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      await _toastChannel.invokeMethod<void>('show', message);
      return;
    } on MissingPluginException {
      // 测试环境未注册原生通道时回退到 Flutter 提示。
    } on PlatformException {
      // 原生提示调用失败时回退到 Flutter 提示。
    }
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
}
