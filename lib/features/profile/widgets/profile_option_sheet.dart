import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 弹出底部抽屉选择单个选项，返回选中的文字。
Future<String?> showProfileOptionSheet({
  required BuildContext context,
  required String title,
  required List<String> options,
  required String selected,
  required String keyPrefix,
  String? note,
}) {
  return showAppSheet<String>(
    context: context,
    builder: (_) => _ProfileOptionSheet(
      title: title,
      options: options,
      selected: selected,
      keyPrefix: keyPrefix,
      note: note,
    ),
  );
}

class _ProfileOptionSheet extends StatelessWidget {
  const _ProfileOptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.keyPrefix,
    this.note,
  });

  final String title;
  final List<String> options;
  final String selected;
  final String keyPrefix;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return AppSheet(
      title: title,
      note: note,
      maxHeightFactor: 0.72,
      children: [
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xs),
            child: Pressable(
              key: ValueKey('$keyPrefix-$option'),
              color: option == selected
                  ? colors.accentSoft
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.md),
              semanticLabel: option,
              selected: option == selected,
              onTap: () => Navigator.of(context).pop(option),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          option,
                          style: text.bodyMedium?.copyWith(
                            color: option == selected
                                ? colors.accent
                                : colors.ink,
                            fontWeight: option == selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (option == selected)
                        Icon(AppIcons.check, size: 18, color: colors.accent),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
