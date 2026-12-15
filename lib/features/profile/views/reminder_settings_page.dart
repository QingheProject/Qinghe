import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/reminder_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_tag.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/services/notifications/course_notifications.dart';

/// 课程提醒：上课提醒与考试提醒，各自开关 + 自定义提前时间。
class ReminderSettingsPage extends StatelessWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<ReminderController>();
    final repository = Get.find<LocalTimetableRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('课程提醒')),
      body: SafeArea(
        top: false,
        child: Obx(() {
          final timetable = repository.active;
          final exams =
              timetable?.exams.where((exam) => exam.hasTime) ?? const [];
          final upcoming = exams.isEmpty
              ? null
              : exams.reduce((a, b) => a.date.isBefore(b.date) ? a : b);

          return AppPageContent(
            child: ListView(
              key: const ValueKey('reminder-settings-scroll'),
              padding: AppPageContent.padding.copyWith(
                bottom: MediaQuery.paddingOf(context).bottom + AppSpace.xl,
              ),
              children: [
                _ReminderCard(
                  key: const ValueKey('reminder-class-card'),
                  icon: AppIcons.notifications,
                  title: '上课提醒',
                  hint: '每节课开始前提醒你，内容含课程名、时间与地点。',
                  enabled: settings.classEnabled,
                  minutes: settings.classLeadMinutes.value,
                  onToggle: (value) =>
                      _apply(context, () => settings.setClassEnabled(value)),
                  onMinutes: (minutes) => _apply(
                    context,
                    () => settings.setClassLeadMinutes(minutes),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                _ReminderCard(
                  key: const ValueKey('reminder-exam-card'),
                  icon: AppIcons.calendarCheck,
                  title: '考试提醒',
                  hint: upcoming == null
                      ? '还没有读到考试安排，导入考试信息后生效。'
                      : '最近一场：${upcoming.courseName} · '
                            '${upcoming.date.month}月${upcoming.date.day}日 '
                            '${upcoming.timeLabel}',
                  enabled: settings.examEnabled,
                  minutes: settings.examLeadMinutes.value,
                  onToggle: (value) =>
                      _apply(context, () => settings.setExamEnabled(value)),
                  onMinutes: (minutes) => _apply(
                    context,
                    () => settings.setExamLeadMinutes(minutes),
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                const _LiveStatusCard(),
                const SizedBox(height: AppSpace.md),
                const _ReminderFootnote(),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _apply(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    await action();
    if (Get.isRegistered<CourseNotifications>()) {
      await Get.find<CourseNotifications>().sync();
    }
  }
}

/// 一条提醒设置：图标 + 标题说明 + 开关 + 提前时间控制区。
class _ReminderCard extends StatefulWidget {
  const _ReminderCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.enabled,
    required this.minutes,
    required this.onToggle,
    required this.onMinutes,
    super.key,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool enabled;
  final int minutes;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onMinutes;

  @override
  State<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<_ReminderCard> {
  late final TextEditingController _field;
  late bool _hours;

  @override
  void initState() {
    super.initState();
    _hours = _useHours(widget.minutes);
    _field = TextEditingController(text: _format(widget.minutes, _hours));
  }

  @override
  void didUpdateWidget(_ReminderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minutes != widget.minutes &&
        _unitMinutes(_field.text) != widget.minutes) {
      _hours = _useHours(widget.minutes);
      _field.text = _format(widget.minutes, _hours);
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  int get _unitFactor => _hours ? 60 : 1;

  int get _maxValue => _hours ? 48 : ReminderController.maxLeadMinutes;

  int get _defaultValue => _hours ? 1 : 15;

  bool _useHours(int minutes) => minutes >= 60 && minutes % 60 == 0;

  String _format(int minutes, bool hours) {
    if (minutes <= 0) return hours ? '1' : '15';
    if (!hours) return '$minutes';
    return '${(minutes / 60).round().clamp(1, 48)}';
  }

  int _unitMinutes(String raw) {
    final value = int.tryParse(raw.trim());
    if (value == null || value <= 0) return 0;
    return value * _unitFactor;
  }

  void _commit() {
    final minutes = _unitMinutes(_field.text);
    if (minutes == 0) {
      _field.text = _format(widget.minutes, _hours);
      return;
    }
    widget.onMinutes(minutes);
  }

  void _step(int delta) {
    final current = int.tryParse(_field.text.trim()) ?? _defaultValue;
    final next = (current + delta).clamp(1, _maxValue);
    _field.text = '$next';
    _commit();
  }

  void _setUnit(bool hours) {
    if (_hours == hours) return;
    setState(() {
      _hours = hours;
      _field.text = _format(widget.minutes, _hours);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final enabled = widget.enabled;

    return AppPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
              AppSpace.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ReminderGlyph(icon: widget.icon, enabled: enabled),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        widget.title,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.hint,
                        style: text.bodySmall?.copyWith(
                          color: colors.inkMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Switch(
                  key: ValueKey('${widget.title}-switch'),
                  value: enabled,
                  onChanged: widget.onToggle,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.lg,
            ),
            child: AnimatedOpacity(
              duration: AppMotion.of(context, AppMotion.fast),
              opacity: enabled ? 1 : 0.58,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '提前时间',
                            style: text.labelMedium?.copyWith(
                              color: colors.inkMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        _UnitChip(
                          label: '分钟',
                          selected: !_hours,
                          enabled: enabled,
                          onTap: () => _setUnit(false),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        _UnitChip(
                          label: '小时',
                          selected: _hours,
                          enabled: enabled,
                          onTap: () => _setUnit(true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _StepButton(
                          key: ValueKey('${widget.title}-minus'),
                          icon: AppIcons.minus,
                          onTap: enabled ? () => _step(-1) : null,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        SizedBox(
                          width: 76,
                          child: TextField(
                            key: ValueKey('${widget.title}-minutes'),
                            controller: _field,
                            enabled: enabled,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: colors.surface,
                              hintText: _hours ? '1' : '15',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (_) => _commit(),
                            onEditingComplete: _commit,
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _StepButton(
                          key: ValueKey('${widget.title}-plus'),
                          icon: AppIcons.add,
                          onTap: enabled ? () => _step(1) : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            enabled ? '保存后立即重排通知' : '开启后可调整提前时间',
                            style: text.labelSmall?.copyWith(
                              color: colors.inkFaint,
                            ),
                          ),
                        ),
                        if (enabled)
                          TextButton(
                            key: ValueKey('${widget.title}-save'),
                            onPressed: _commit,
                            style: TextButton.styleFrom(
                              foregroundColor: colors.accent,
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              textStyle: text.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('保存'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片左上角的图标块，随开关在强调色与中性色之间切换。
class _ReminderGlyph extends StatelessWidget {
  const _ReminderGlyph({required this.icon, required this.enabled});

  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedContainer(
      duration: AppMotion.of(context, const Duration(milliseconds: 200)),
      curve: AppMotion.emphasized,
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: enabled ? colors.accentSoft : colors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(
        icon,
        size: 19,
        color: enabled ? colors.accent : colors.inkMuted,
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap, super.key});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      color: colors.surface,
      pressedColor: context.buttonSurface,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(
          icon,
          size: 16,
          color: onTap == null ? colors.inkFaint : colors.inkMuted,
        ),
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  const _UnitChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: enabled && !selected ? onTap : null,
      color: selected ? colors.accentSoft : colors.surface,
      pressedColor: context.buttonSurface,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      semanticLabel: label,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: text.labelSmall?.copyWith(
            color: selected ? colors.accent : colors.inkMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// 实时通知的状态：说明它在通知栏怎么展示，并给出小米焦点通知的授权情况。
class _LiveStatusCard extends StatefulWidget {
  const _LiveStatusCard();

  @override
  State<_LiveStatusCard> createState() => _LiveStatusCardState();
}

class _LiveStatusCardState extends State<_LiveStatusCard> {
  Future<LiveNotificationStatus>? _status;

  @override
  void initState() {
    super.initState();
    _status = Get.isRegistered<CourseNotifications>()
        ? Get.find<CourseNotifications>().status()
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;

    return AppPanel(
      key: const ValueKey('reminder-live-status'),
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    AppIcons.notifications,
                    size: 19,
                    color: colors.inkMuted,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '上课中的实时通知',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '上课期间在通知栏置顶显示当前课程与进度，展开通知可以查看详情；'
                        'Android 16 还会在状态栏与锁屏显示胶囊。',
                        style: text.bodySmall?.copyWith(
                          color: colors.inkMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_status case final future?) ...[
              const SizedBox(height: AppSpace.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: FutureBuilder<LiveNotificationStatus>(
                  future: future,
                  builder: (context, snapshot) {
                    final status = snapshot.data;
                    if (status == null || !status.supported) {
                      return _StatusLine(
                        label: '当前设备',
                        value: '不支持实时通知',
                        tone: AppTagTone.faint,
                      );
                    }
                    return Column(
                      children: [
                        _StatusLine(
                          label: '系统实时通知',
                          value: status.canPromote ? '可用' : '普通通知',
                          tone: status.canPromote
                              ? AppTagTone.accent
                              : AppTagTone.neutral,
                        ),
                        if (status.isXiaomi) ...[
                          const SizedBox(height: AppSpace.sm),
                          _StatusLine(
                            label: '小米焦点通知（超级岛）',
                            value: status.focusPermission ? '已授权' : '未授权',
                            tone: status.focusPermission
                                ? AppTagTone.accent
                                : AppTagTone.faint,
                          ),
                          if (!status.focusPermission) ...[
                            const SizedBox(height: AppSpace.xs),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  AppIcons.info,
                                  size: 13,
                                  color: colors.inkFaint,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '超级岛只在应用获得小米焦点通知权限后显示，'
                                    '需要向小米提交申请；未授权时其它通知不受影响。',
                                    style: text.labelSmall?.copyWith(
                                      color: colors.inkFaint,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final AppTagTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: colors.inkMuted),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        AppTag(label: value, tone: tone),
      ],
    );
  }
}

class _ReminderFootnote extends StatelessWidget {
  const _ReminderFootnote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(AppIcons.info, size: 14, color: colors.inkFaint),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              '修改后会自动重排通知；提醒时间最长为 2 天。'
              '上课中的实时通知由系统在状态栏展示，展开通知可查看课程与进度。',
              style: text.labelSmall?.copyWith(
                color: colors.inkMuted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
