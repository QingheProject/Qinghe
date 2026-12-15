import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_button.dart';
import 'package:qinghe_app/app/widgets/app_sheet.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/sources/school_registry.dart';
import 'package:qinghe_app/data/sources/school_source.dart';

/// 选择学校：可搜索、按首字母分组，右侧字母索引快速跳转。
///
/// 列表来自已适配学校的登记表；列表之外的学校可手动填写，仅使用文件导入。
class SchoolPickerPage extends StatefulWidget {
  const SchoolPickerPage({this.selected = '', super.key});

  final String selected;

  @override
  State<SchoolPickerPage> createState() => _SchoolPickerPageState();
}

class _SchoolPickerPageState extends State<SchoolPickerPage> {
  static const _headerHeight = 28.0;
  static const _rowHeight = 52.0;
  static const _groupGap = 16.0;

  final _search = TextEditingController();
  final _scroll = ScrollController();
  String? _activeLetter;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim();

  List<SchoolSource> get _matches {
    final query = _query.toLowerCase();
    final sources = SchoolRegistry.sources;
    if (query.isEmpty) return sources;
    return [
      for (final source in sources)
        if (source.school.toLowerCase().contains(query) ||
            source.initial.toLowerCase() == query)
          source,
    ];
  }

  /// 按首字母分组，字母顺序排列。
  Map<String, List<SchoolSource>> get _groups {
    final groups = <String, List<SchoolSource>>{};
    for (final source in _matches) {
      (groups[source.initial.toUpperCase()] ??= []).add(source);
    }
    for (final list in groups.values) {
      list.sort((a, b) => a.school.compareTo(b.school));
    }
    final keys = groups.keys.toList()..sort();
    return {for (final key in keys) key: groups[key]!};
  }

  void _pick(String school) => Get.back<Object?>(result: school);

  /// 每个字母分组的滚动偏移，与列表里的固定行高一一对应。
  Map<String, double> _offsets(Map<String, List<SchoolSource>> groups) {
    final offsets = <String, double>{};
    var top = 0.0;
    for (final entry in groups.entries) {
      offsets[entry.key] = top;
      top += _headerHeight + entry.value.length * _rowHeight + _groupGap;
    }
    return offsets;
  }

  void _jumpTo(String letter, {required bool animate}) {
    final offsets = _offsets(_groups);
    final target = offsets[letter];
    if (target == null || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final offset = target.clamp(0.0, max).toDouble();
    if (animate) {
      _scroll.animateTo(
        offset,
        duration: AppMotion.of(context, const Duration(milliseconds: 240)),
        curve: AppMotion.emphasized,
      );
    } else {
      _scroll.jumpTo(offset);
    }
  }

  void _selectLetter(String letter, bool dragging) {
    if (_activeLetter != letter) {
      setState(() => _activeLetter = letter);
    }
    _jumpTo(letter, animate: !dragging);
  }

  void _endLetterSelection() {
    if (_activeLetter != null) {
      setState(() => _activeLetter = null);
    }
  }

  /// 手动填写列表之外的学校。
  Future<void> _enterOtherSchool() async {
    final name = await showAppSheet<String>(
      context: context,
      builder: (_) => _OtherSchoolSheet(initial: _query),
    );
    if (!mounted || name == null || name.isEmpty) return;
    _pick(name);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final groups = _groups;
    final letters = groups.keys.toList();
    final selected = widget.selected.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('选择学校')),
      body: SafeArea(
        top: false,
        child: AppPageContent(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.xl,
                  vertical: AppSpace.sm,
                ),
                child: TextField(
                  key: const ValueKey('school-search-field'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() => _activeLetter = null),
                  style: text.bodyMedium,
                  decoration: InputDecoration(
                    hintText: '搜索学校名称或首字母',
                    prefixIcon: Icon(
                      AppIcons.search,
                      size: 20,
                      color: colors.inkMuted,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '清空搜索',
                            onPressed: () => setState(() {
                              _search.clear();
                              _activeLetter = null;
                            }),
                            icon: const Icon(AppIcons.close, size: 18),
                          ),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: groups.isEmpty
                    ? _EmptyResult(
                        query: _query,
                        onUseQuery: () => _pick(_query),
                        onManual: _enterOtherSchool,
                      )
                    : Stack(
                        children: [
                          ListView(
                            key: const ValueKey('school-list'),
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.xl,
                              0,
                              32,
                              AppSpace.xl,
                            ),
                            children: [
                              for (final entry in groups.entries) ...[
                                _LetterHeader(
                                  letter: entry.key,
                                  height: _headerHeight,
                                ),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.lg,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: colors.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.lg,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        for (final source in entry.value)
                                          SizedBox(
                                            height: _rowHeight,
                                            child: _SchoolRow(
                                              source: source,
                                              selected:
                                                  source.school == selected,
                                              onTap: () => _pick(source.school),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: _groupGap),
                              ],
                            ],
                          ),
                          Positioned(
                            top: 0,
                            bottom: 0,
                            right: 0,
                            child: _LetterIndex(
                              letters: letters,
                              activeLetter: _activeLetter,
                              onSelected: _selectLetter,
                              onEnd: _endLetterSelection,
                            ),
                          ),
                          if (_activeLetter != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Align(
                                  alignment: Alignment.center,
                                  child: Container(
                                    key: const ValueKey('school-active-letter'),
                                    width: 56,
                                    height: 56,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: colors.ink.withValues(alpha: 0.86),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                    ),
                                    child: Text(
                                      _activeLetter!,
                                      style: text.titleLarge?.copyWith(
                                        color: colors.canvas,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  AppSpace.xs,
                  AppSpace.xl,
                  AppSpace.md,
                ),
                child: AppButton(
                  label: '找不到学校？手动填写',
                  tone: AppButtonTone.secondary,
                  expand: true,
                  dense: true,
                  icon: AppIcons.edit,
                  onPressed: _enterOtherSchool,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LetterHeader extends StatelessWidget {
  const _LetterHeader({required this.letter, required this.height});

  final String letter;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      key: ValueKey('school-letter-$letter'),
      height: height,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            letter,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.inkFaint,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _SchoolRow extends StatelessWidget {
  const _SchoolRow({
    required this.source,
    required this.selected,
    required this.onTap,
  });

  final SchoolSource source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      key: ValueKey('school-${source.school}'),
      color: selected ? colors.accentSoft : Colors.transparent,
      pressedColor: context.buttonSurface,
      selected: selected,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        child: Row(
          children: [
            Expanded(
              child: Text(
                source.school,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(
                  color: selected ? colors.accent : colors.ink,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              Icon(AppIcons.check, size: 18, color: colors.accent)
            else
              Icon(AppIcons.chevronRight, size: 16, color: colors.inkFaint),
          ],
        ),
      ),
    );
  }
}

class _LetterIndex extends StatelessWidget {
  static const _maxItemHeight = 20.0;

  const _LetterIndex({
    required this.letters,
    required this.activeLetter,
    required this.onSelected,
    required this.onEnd,
  });

  final List<String> letters;
  final String? activeLetter;
  final void Function(String letter, bool dragging) onSelected;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    if (letters.length < 2) return const SizedBox.shrink();
    return SizedBox(
      width: 32,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemHeight = (constraints.maxHeight / letters.length)
              .clamp(0.0, _maxItemHeight)
              .toDouble();
          final totalHeight = itemHeight * letters.length;
          final topInset = ((constraints.maxHeight - totalHeight) / 2)
              .clamp(0.0, double.infinity)
              .toDouble();
          String letterAt(Offset position) {
            final local = position.dy - topInset;
            return letters[(local / itemHeight).floor().clamp(
              0,
              letters.length - 1,
            )];
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) =>
                onSelected(letterAt(details.localPosition), false),
            onTapUp: (_) => onEnd(),
            onTapCancel: onEnd,
            onVerticalDragStart: (details) =>
                onSelected(letterAt(details.localPosition), true),
            onVerticalDragUpdate: (details) =>
                onSelected(letterAt(details.localPosition), true),
            onVerticalDragEnd: (_) => onEnd(),
            onVerticalDragCancel: onEnd,
            child: SizedBox(
              width: 32,
              height: constraints.maxHeight,
              child: Align(
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final letter in letters)
                      _LetterItem(
                        key: ValueKey('school-index-letter-$letter'),
                        height: itemHeight,
                        letter: letter,
                        active: letter == activeLetter,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LetterItem extends StatelessWidget {
  const _LetterItem({
    required this.height,
    required this.letter,
    required this.active,
    super.key,
  });

  final double height;
  final String letter;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          letter,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: active ? colors.accent : colors.inkMuted,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _EmptyResult extends StatelessWidget {
  const _EmptyResult({
    required this.query,
    required this.onUseQuery,
    required this.onManual,
  });

  final String query;
  final VoidCallback onUseQuery;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        children: [
          Icon(AppIcons.school, size: 32, color: colors.inkFaint),
          const SizedBox(height: AppSpace.md),
          Text(
            query.isEmpty ? '没有可用的学校' : '没有找到「$query」',
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            '列表之外的学校暂不支持教务导入，可在课表中手动添加课程。',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
          const SizedBox(height: AppSpace.lg),
          if (query.isNotEmpty)
            AppButton(label: '使用「$query」', expand: true, onPressed: onUseQuery)
          else
            AppButton(label: '手动填写学校', expand: true, onPressed: onManual),
        ],
      ),
    );
  }
}

class _OtherSchoolSheet extends StatefulWidget {
  const _OtherSchoolSheet({required this.initial});

  final String initial;

  @override
  State<_OtherSchoolSheet> createState() => _OtherSchoolSheetState();
}

class _OtherSchoolSheetState extends State<_OtherSchoolSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = _controller.text.trim();
    return AnimatedPadding(
      duration: AppMotion.of(context, AppMotion.fast),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheet(
        title: '手动填写学校',
        subtitle: '列表之外的学校暂不支持教务导入，可在课表中手动添加课程。',
        footer: AppButton(
          label: '使用该学校',
          expand: true,
          onPressed: name.isEmpty
              ? null
              : () => Navigator.of(context).pop(name),
        ),
        children: [
          TextField(
            key: const ValueKey('school-other-field'),
            controller: _controller,
            autofocus: true,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (name.isNotEmpty) Navigator.of(context).pop(name);
            },
            style: text.bodyMedium,
            decoration: const InputDecoration(
              hintText: '填写学校名称',
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}
