import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/app_tag.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/models/timetable.dart';
import 'package:qinghe_app/data/repositories/local_timetable_repository.dart';
import 'package:qinghe_app/features/timetable_setup/views/semester_config_page.dart';
import 'package:qinghe_app/services/notifications/course_notifications.dart';

enum _TimetableAction { rename, delete }

/// 多课表管理：切换当前课表、重命名、删除与新建。
class TimetableManagerPage extends StatefulWidget {
  const TimetableManagerPage({super.key});

  @override
  State<TimetableManagerPage> createState() => _TimetableManagerPageState();
}

class _TimetableManagerPageState extends State<TimetableManagerPage> {
  final _repository = Get.find<LocalTimetableRepository>();

  Future<void> _create() async {
    await Get.toNamed<Object?>(
      AppRoutes.semesterConfig,
      arguments: const SemesterConfigArgs(createNew: true),
    );
  }

  Future<void> _syncNotifications() async {
    if (!Get.isRegistered<CourseNotifications>()) return;
    await Get.find<CourseNotifications>().sync();
  }

  Future<void> _activate(Timetable table) async {
    try {
      await _repository.setActive(table.id);
      await _syncNotifications();
      if (mounted) await showAppToast(context, '已切换到「${table.config.name}」');
    } on FormatException catch (error) {
      if (mounted) await showAppToast(context, error.message);
    }
  }

  Future<void> _openActions(Timetable table) async {
    final action = await showAppSheet<_TimetableAction>(
      context: context,
      builder: (sheetContext) => AppSheet(
        title: table.config.name,
        subtitle: '${table.config.weekCount} 周 · ${table.rules.length} 条安排',
        children: [
          AppListGroup(
            children: [
              AppListRow(
                key: const ValueKey('timetable-action-rename'),
                icon: AppIcons.edit,
                title: '重命名',
                onTap: () =>
                    Navigator.of(sheetContext).pop(_TimetableAction.rename),
              ),
              AppListRow(
                key: const ValueKey('timetable-action-delete'),
                icon: AppIcons.delete,
                title: '删除',
                onTap: () =>
                    Navigator.of(sheetContext).pop(_TimetableAction.delete),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _TimetableAction.rename:
        await _rename(table);
      case _TimetableAction.delete:
        await _delete(table);
    }
  }

  Future<void> _rename(Timetable table) async {
    final name = await showAppSheet<String>(
      context: context,
      builder: (_) => _RenameSheet(initial: table.config.name),
    );
    if (!mounted || name == null) return;
    try {
      await _repository.rename(table.id, name);
      if (mounted) await showAppToast(context, '课表已重命名');
    } on FormatException catch (error) {
      if (mounted) await showAppToast(context, error.message);
    }
  }

  Future<void> _delete(Timetable table) async {
    final confirmed = await showAppSheet<bool>(
      context: context,
      builder: (sheetContext) => AppSheet(
        title: '删除课表',
        actions: [
          AppBarActionButton(
            key: const ValueKey('timetable-delete-confirm'),
            label: '删除',
            foregroundColor: Theme.of(sheetContext).colorScheme.error,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
        ],
        children: [
          Text(
            '将删除「${table.config.name}」的学期配置、${table.rules.length} 条安排与考试，无法恢复。',
            style: Theme.of(sheetContext).textTheme.bodySmall,
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await _repository.remove(table.id);
      await _syncNotifications();
      if (mounted) await showAppToast(context, '已删除「${table.config.name}」');
    } on FormatException catch (error) {
      if (mounted) await showAppToast(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;

    return AppFormPage(
      title: '课表管理',
      scrollKey: const ValueKey('timetable-manager-scroll'),
      actions: [
        AppBarActionButton(
          key: const ValueKey('timetable-new-button'),
          label: '新建',
          onPressed: _create,
        ),
      ],
      children: [
        Text(
          '点击课表即可切换当前使用；右侧按钮可重命名或删除。',
          style: text.bodySmall?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppSpace.md),
        Obx(() {
          final tables = _repository.timetables;
          if (tables.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xl),
              child: Column(
                children: [
                  Icon(AppIcons.table, size: 22, color: colors.inkFaint),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '还没有课表，点右上角「新建」添加。',
                    style: text.bodySmall?.copyWith(color: colors.inkMuted),
                  ),
                ],
              ),
            );
          }
          final activeId = _repository.active?.id;
          return AppListGroup(
            children: [
              for (final table in tables)
                AppListRow(
                  key: ValueKey('timetable-row-${table.id}'),
                  icon: table.id == activeId
                      ? AppIcons.calendarCheck
                      : AppIcons.calendar,
                  title: table.config.name,
                  subtitle:
                      '${table.config.weekCount} 周 · ${table.rules.length} 条安排',
                  onTap: table.id == activeId ? null : () => _activate(table),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (table.id == activeId) ...[
                        const AppTag(label: '当前', tone: AppTagTone.accent),
                        const SizedBox(width: AppSpace.xs),
                      ],
                      Pressable(
                        key: ValueKey('timetable-more-${table.id}'),
                        onTap: () => _openActions(table),
                        semanticLabel: '管理「${table.config.name}」',
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        pressedColor: context.buttonSurface,
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Center(
                            child: Icon(
                              AppIcons.edit,
                              size: 16,
                              color: colors.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.initial});

  final String initial;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppSheet(
      title: '重命名课表',
      actions: [
        AppBarActionButton(
          key: const ValueKey('timetable-rename-save'),
          label: '保存',
          onPressed: _controller.text.trim().isEmpty ? null : _submit,
        ),
      ],
      children: [
        TextField(
          key: const ValueKey('timetable-rename-field'),
          controller: _controller,
          autofocus: true,
          maxLength: 80,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
          style: text.bodyMedium,
          decoration: const InputDecoration(
            counterText: '',
            hintText: '例如：2026 秋季学期',
          ),
        ),
      ],
    );
  }
}
