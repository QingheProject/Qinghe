import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 导入方式：教务系统、粘贴 JSON 或扫码，以及当前待导入数据。
class ImportSourcePanel extends StatelessWidget {
  const ImportSourcePanel({
    required this.schoolSubtitle,
    required this.ruleCount,
    required this.onJson,
    required this.onSchool,
    required this.onScan,
    required this.onClear,
    this.draftLabel,
    super.key,
  });

  final String schoolSubtitle;
  final int ruleCount;

  /// 已读取数据的来源名称。
  final String? draftLabel;

  /// 打开粘贴 JSON 页面。
  final VoidCallback? onJson;

  /// 使用教务系统导入。
  final VoidCallback? onSchool;

  /// 扫描课表二维码导入。
  final VoidCallback? onScan;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final loaded = draftLabel != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SourceButton(
          key: const ValueKey('import-jwxt'),
          icon: AppIcons.school,
          title: '教务系统',
          subtitle: schoolSubtitle,
          onTap: onSchool,
        ),
        const SizedBox(height: AppSpace.sm),
        _SourceButton(
          key: const ValueKey('import-json'),
          icon: AppIcons.code,
          title: '粘贴 JSON',
          subtitle: '直接输入课表 JSON，可插入模板',
          onTap: onJson,
        ),
        const SizedBox(height: AppSpace.sm),
        _SourceButton(
          key: const ValueKey('import-scan'),
          icon: AppIcons.scan,
          title: '扫码导入',
          subtitle: '扫描同学分享的课表二维码',
          onTap: onScan,
        ),
        if (loaded) ...[
          const SizedBox(height: AppSpace.sm),
          _LoadedStrip(
            label: draftLabel ?? '',
            count: ruleCount,
            onClear: onClear,
          ),
        ],
      ],
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$title，$subtitle',
      child: Pressable(
        color: colors.surface,
        pressedColor: context.buttonSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.md,
            AppSpace.sm,
            AppSpace.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.inkMuted),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: text.titleMedium?.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.sm),
                child: Icon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: colors.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadedStrip extends StatelessWidget {
  const _LoadedStrip({
    required this.label,
    required this.count,
    required this.onClear,
  });

  final String label;
  final int count;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, 4, 4, 4),
        decoration: BoxDecoration(
          color: colors.accentSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Icon(AppIcons.checkCircle, size: 17, color: colors.accent),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                '$label · 已读取 $count 条安排',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium,
              ),
            ),
            IconButton(
              onPressed: onClear,
              tooltip: '移除已读取的数据',
              icon: const Icon(AppIcons.close, size: 18),
              color: colors.inkMuted,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
