import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 与输入框同高的选择项，点击后弹出抽屉选择。
class ProfileSelectorField extends StatelessWidget {
  const ProfileSelectorField({
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final String placeholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final filled = value.trim().isNotEmpty;
    return Pressable(
      color: colors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.md),
      semanticLabel: filled ? '已选$label $value，点击更换' : '选择$label',
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.inkMuted),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  filled ? value : placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: filled ? colors.ink : colors.inkMuted,
                  ),
                ),
              ),
              Icon(AppIcons.chevronDown, size: 16, color: colors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}
