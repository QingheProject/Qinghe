import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/features/profile/widgets/profile_options.dart';

/// 单独的专业选择页，支持搜索、按首字母排序与右侧字母索引。
class ProfileMajorPickerPage extends StatefulWidget {
  const ProfileMajorPickerPage({required this.selected, super.key});

  final String selected;

  @override
  State<ProfileMajorPickerPage> createState() => _ProfileMajorPickerPageState();
}

class _ProfileMajorPickerPageState extends State<ProfileMajorPickerPage> {
  static const _headerHeight = 28.0;
  static const _rowHeight = 52.0;
  static const _groupGap = 16.0;

  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';
  String? _activeLetter;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _pick(String major) => Get.back<Object?>(result: major);

  Map<String, List<ProfileMajor>> get _groups {
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? ProfileOptions.majors
        : ProfileOptions.majors.where((major) {
            return major.name.toLowerCase().contains(query) ||
                major.initial.toLowerCase() == query;
          });
    final groups = <String, List<ProfileMajor>>{};
    for (final major in filtered) {
      groups.putIfAbsent(major.initial, () => <ProfileMajor>[]).add(major);
    }
    final letters = groups.keys.toList()..sort();
    return {
      for (final letter in letters)
        letter: groups[letter]!..sort((a, b) => a.name.compareTo(b.name)),
    };
  }

  void _jumpTo(String letter, {required bool animate}) {
    final target = _offsets(_groups)[letter];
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

  Map<String, double> _offsets(Map<String, List<ProfileMajor>> groups) {
    final offsets = <String, double>{};
    var top = 0.0;
    for (final entry in groups.entries) {
      offsets[entry.key] = top;
      top += _headerHeight + entry.value.length * _rowHeight + _groupGap;
    }
    return offsets;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final groups = _groups;
    final letters = groups.keys.toList();
    final selected = widget.selected.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('选择专业')),
      body: SafeArea(
        top: false,
        child: AppPageContent(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  AppSpace.sm,
                  AppSpace.xl,
                  AppSpace.sm,
                ),
                child: TextField(
                  key: const ValueKey('major-search-field'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => setState(() {
                    _query = value;
                    _activeLetter = null;
                  }),
                  style: text.bodyMedium,
                  decoration: InputDecoration(
                    hintText: '搜索专业名称或首字母',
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
                              _query = '';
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
                    ? Center(child: Text('没有找到相关专业', style: text.bodySmall))
                    : Stack(
                        children: [
                          ListView(
                            key: const ValueKey('profile-major-scroll'),
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.xl,
                              0,
                              32,
                              AppSpace.xl,
                            ),
                            children: [
                              for (final entry in groups.entries) ...[
                                SizedBox(
                                  height: _headerHeight,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Text(
                                        entry.key,
                                        style: text.labelMedium?.copyWith(
                                          color: colors.inkFaint,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  ),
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
                                        for (final major in entry.value)
                                          SizedBox(
                                            height: _rowHeight,
                                            child: _MajorRow(
                                              key: ValueKey(
                                                'profile-major-option-${major.name}',
                                              ),
                                              name: major.name,
                                              selected: major.name == selected,
                                              onTap: () => _pick(major.name),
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
                            right: 0,
                            top: 0,
                            bottom: 0,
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
                                    key: const ValueKey(
                                      'profile-major-active-letter',
                                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _MajorRow extends StatelessWidget {
  const _MajorRow({
    required this.name,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Pressable(
      color: selected ? colors.accentSoft : Colors.transparent,
      pressedColor: context.buttonSurface,
      selected: selected,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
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
                        key: ValueKey('profile-major-letter-$letter'),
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
