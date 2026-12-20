import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/features/schedule/controllers/schedule_controller.dart';

/// 顶部的「日 / 周」分段切换：选中块整块滑到对应那一侧。
class ScheduleViewSwitcher extends StatelessWidget {
  const ScheduleViewSwitcher({
    required this.mode,
    required this.onChanged,
    super.key,
  });

  final ScheduleViewMode mode;
  final ValueChanged<ScheduleViewMode> onChanged;

  static const _labels = {
    ScheduleViewMode.day: '日',
    ScheduleViewMode.week: '周',
  };

  /// 两段等宽，选中块才能整块滑过去。
  static const _segmentWidth = 38.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDay = mode == ScheduleViewMode.day;

    return Semantics(
      label: '切换课表视图',
      child: Container(
        key: const ValueKey('schedule-view-switcher'),
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: AppMotion.of(context, AppMotion.medium),
              curve: AppMotion.emphasized,
              alignment: isDay ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                width: _segmentWidth,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in _labels.entries)
                  _Segment(
                    label: entry.key.name,
                    display: entry.value,
                    selected: mode == entry.key,
                    onTap: () => onChanged(entry.key),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.display,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String display;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: ScheduleViewSwitcher._segmentWidth,
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label视图',
        child: ExcludeSemantics(
          child: Pressable(
            key: ValueKey('schedule-view-$label'),
            onTap: selected ? null : onTap,
            pressedColor: context.buttonSurface,
            selected: selected,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            semanticLabel: '$label视图',
            child: Center(
              child: Text(
                display,
                style: text.labelMedium?.copyWith(
                  color: selected ? colors.ink : colors.inkMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
