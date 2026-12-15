import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/features/profile/widgets/profile_options.dart';

/// 单独的专业选择页，支持搜索与按首字母排序，选好后返回「编辑个人信息」。
class ProfileMajorPickerPage extends StatefulWidget {
  const ProfileMajorPickerPage({required this.selected, super.key});

  final String selected;

  @override
  State<ProfileMajorPickerPage> createState() => _ProfileMajorPickerPageState();
}

class _ProfileMajorPickerPageState extends State<ProfileMajorPickerPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final groups = _groups;
    final selected = widget.selected.trim();

    return AppFormPage(
      title: '选择专业',
      scrollKey: const ValueKey('profile-major-scroll'),
      children: [
        TextField(
          key: const ValueKey('major-search-field'),
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value),
          style: text.bodyMedium,
          decoration: InputDecoration(
            hintText: '搜索专业名称或首字母',
            prefixIcon: Icon(AppIcons.search, size: 20, color: colors.inkMuted),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: '清空搜索',
                    onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    }),
                    icon: const Icon(AppIcons.close, size: 18),
                  ),
            isDense: true,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xxl),
            child: Text(
              '没有找到相关专业',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ),
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
            child: Text(entry.key, style: text.labelMedium),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                children: [
                  for (final major in entry.value)
                    _MajorRow(
                      key: ValueKey('profile-major-option-${major.name}'),
                      name: major.name,
                      selected: major.name == selected,
                      onTap: () => _pick(major.name),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
        ],
      ],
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
