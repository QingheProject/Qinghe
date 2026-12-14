import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/utils/formatters.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';

const _greens = [
  Color(0xFFDCE9DF),
  Color(0xFFADD7B9),
  Color(0xFF77BD91),
  Color(0xFF438F66),
  Color(0xFF205E40),
];

class CourseActivityHeatmap extends StatelessWidget {
  const CourseActivityHeatmap({
    required this.activity,
    required this.today,
    super.key,
  });

  final List<({DateTime date, int count})> activity;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const week = DateTime.daysPerWeek;
    return Semantics(
      container: true,
      label: '课程活跃',
      child: AppPanel(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Table(
                  columnWidths: const {0: IntrinsicColumnWidth()},
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      children: [
                        const SizedBox.shrink(),
                        for (var day = 1; day <= week; day++)
                          Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                weekdayLabel(day).substring(2),
                                style: text.labelSmall,
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (var start = 0; start < activity.length; start += week)
                      TableRow(
                        children: [
                          _WeekDate(date: activity[start].date),
                          for (var offset = 0; offset < week; offset++)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpace.xs),
                              child: start + offset < activity.length
                                  ? _DayCell(
                                      day: activity[start + offset],
                                      today: today,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('少', style: text.labelSmall),
                    const SizedBox(width: AppSpace.xs),
                    for (final color in _greens)
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    const SizedBox(width: AppSpace.xs),
                    Text('多', style: text.labelSmall),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekDate extends StatelessWidget {
  const _WeekDate({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final label = '${date.month}月${date.day}日';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs, right: AppSpace.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 96),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            semanticsLabel: '${date.year}年$label，${weekdayLabel(date.weekday)}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.today});

  final ({DateTime date, int count}) day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final count = day.count;
    final isToday = DateUtils.isSameDay(day.date, today);
    final date = day.date;
    final level = count.clamp(0, _greens.length - 1);
    final label = '${isToday ? '今天，' : ''}${date.month}月${date.day}日，$count 次课';
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final swatch = DecoratedBox(
      decoration: BoxDecoration(
        color: _greens[level],
        borderRadius: BorderRadius.circular(isToday ? 3 : AppRadius.xs),
      ),
    );
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: LayoutBuilder(
            builder: (context, constraints) => Tooltip(
              triggerMode: TooltipTriggerMode.tap,
              message: '课程: $count',
              preferBelow: false,
              verticalOffset: constraints.maxWidth / 2 + AppSpace.xs,
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
              margin: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
              decoration: ShapeDecoration(
                color: colors.ink,
                shape: const _CountBubbleShape(),
              ),
              textStyle: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: colors.canvas),
              child: AspectRatio(
                aspectRatio: 1,
                child: isToday
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                          border: Border.all(
                            color: dark
                                ? const Color(0xFFB8E4C5)
                                : const Color(0xFF102E20),
                            width: 2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: swatch,
                        ),
                      )
                    : swatch,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountBubbleShape extends ShapeBorder {
  const _CountBubbleShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const arrowHeight = 6.0;
    final body = Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      rect.bottom - arrowHeight,
    );
    final center = rect.center.dx;
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(AppRadius.sm)),
      )
      ..moveTo(center - arrowHeight, body.bottom - 1)
      ..lineTo(center + arrowHeight, body.bottom - 1)
      ..lineTo(center, rect.bottom)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
