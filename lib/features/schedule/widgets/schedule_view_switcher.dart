import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/features/schedule/controllers/schedule_controller.dart';

/// 顶部的「日 / 周」切换：等宽的选中块滑到选中项，文字颜色与字重跟着过渡。
class ScheduleViewSwitcher extends StatefulWidget {
  const ScheduleViewSwitcher({
    required this.mode,
    required this.onChanged,
    super.key,
  });

  final ScheduleViewMode mode;
  final ValueChanged<ScheduleViewMode> onChanged;

  @override
  State<ScheduleViewSwitcher> createState() => _ScheduleViewSwitcherState();
}

class _ScheduleViewSwitcherState extends State<ScheduleViewSwitcher>
    with SingleTickerProviderStateMixin {
  static const _modes = [ScheduleViewMode.day, ScheduleViewMode.week];
  static const _segmentWidth = 40.0;
  static const _height = 34.0;
  static const _padding = 3.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: _indexOf(widget.mode),
  );

  static double _indexOf(ScheduleViewMode mode) =>
      _modes.indexOf(mode).toDouble();

  @override
  void didUpdateWidget(ScheduleViewSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode == widget.mode) return;
    final target = _indexOf(widget.mode);
    if (AppMotion.reduced(context)) {
      _controller.value = target;
    } else {
      _controller.animateTo(target, curve: AppMotion.emphasized);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: '切换课表视图',
      child: Container(
        key: const ValueKey('schedule-view-switcher'),
        height: _height,
        padding: const EdgeInsets.all(_padding),
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: SizedBox(
          width: _segmentWidth * _modes.length,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Stack(
                children: [
                  // 选中块：按当前进度在两个等宽段之间滑动。
                  Positioned(
                    left: t * _segmentWidth,
                    top: 0,
                    bottom: 0,
                    width: _segmentWidth,
                    child: DecoratedBox(
                      key: const ValueKey('schedule-view-indicator'),
                      decoration: BoxDecoration(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, mode) in _modes.indexed)
                        _Segment(
                          mode: mode,
                          selected: widget.mode == mode,
                          // 1 = 选中、0 = 未选中，随滑块位置渐变。
                          emphasis: (1 - (t - index).abs()).clamp(0.0, 1.0),
                          onTap: () => widget.onChanged(mode),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.mode,
    required this.selected,
    required this.emphasis,
    required this.onTap,
  });

  final ScheduleViewMode mode;
  final bool selected;
  final double emphasis;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final label = mode == ScheduleViewMode.day ? '日' : '周';
    final color = Color.lerp(colors.inkMuted, colors.onAccent, emphasis)!;
    final weight = FontWeight.lerp(FontWeight.w600, FontWeight.w700, emphasis)!;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label视图',
        child: ExcludeSemantics(
          child: Pressable(
            key: ValueKey('schedule-view-${mode.name}'),
            onTap: selected ? null : onTap,
            pressedColor: context.buttonSurface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            semanticLabel: '$label视图',
            child: Center(
              child: Text(
                label,
                style: text.labelMedium?.copyWith(
                  color: color,
                  fontWeight: weight,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
