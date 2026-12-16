import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_bar_action.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/data/import/timetable_import.dart';
import 'package:qinghe_app/features/timetable_setup/widgets/setup_page.dart';

/// 粘贴 JSON 导入课表：直接在输入框里写或粘贴 JSON，可一键插入模板。
class JsonImportPage extends StatefulWidget {
  const JsonImportPage({super.key, this.initialText});

  /// 打开时预先填入的内容，便于从上次输入继续改。
  final String? initialText;

  @override
  State<JsonImportPage> createState() => _JsonImportPageState();
}

class _JsonImportPageState extends State<JsonImportPage> {
  late final _controller = TextEditingController(
    text: widget.initialText ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid => _controller.text.trim().isNotEmpty;

  void _fillTemplate() {
    setState(() {
      _controller.text = TimetableImport.jsonTemplate;
      _error = null;
    });
  }

  void _onChanged() {
    setState(() {
      _error = null;
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    try {
      final draft = TimetableImport.parseJson(_controller.text);
      Get.back<Object?>(result: draft);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;

    return SetupPage(
      title: '粘贴 JSON',
      description: '粘贴课表 JSON，或插入模板后改成自己的课表。',
      actions: [
        AppBarActionButton(
          key: const ValueKey('json-import-submit'),
          label: '导入',
          onPressed: _valid ? _submit : null,
        ),
      ],
      children: [
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('JSON 内容', style: text.titleMedium)),
                  TextButton.icon(
                    key: const ValueKey('json-insert-template'),
                    onPressed: _fillTemplate,
                    icon: const Icon(AppIcons.copy, size: 16),
                    label: const Text('插入模板'),
                  ),
                ],
              ),
              if (_error case final message?) ...[
                const SizedBox(height: AppSpace.sm),
                _JsonNotice(message),
              ],
              const SizedBox(height: AppSpace.sm),
              TextField(
                key: const ValueKey('json-input'),
                controller: _controller,
                minLines: 12,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => _onChanged(),
                style: text.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  height: 1.45,
                ),
                decoration: const InputDecoration(
                  hintText: '{ "version": 1, "courses": [ … ] }',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                '模板包含学期配置与一门示例课程，修改后点右上角「导入」。',
                style: text.labelSmall?.copyWith(color: colors.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JsonNotice extends StatelessWidget {
  const _JsonNotice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint =
        theme.inputDecorationTheme.errorStyle?.color ?? theme.colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            tint.withValues(alpha: 0.08),
            context.colors.surface,
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.error, color: tint, size: 18),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
