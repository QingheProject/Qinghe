import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_tag.dart';
import 'package:qinghe_app/app/widgets/brand_mark.dart';

const _repository = 'https://github.com/QingheProject/Qinghe';
const _author = 'TeAnli';
const _qqGroup = '1135791915';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  static const _qqGroupChannel = MethodChannel(
    'dev.qinghe.qinghe_app/qq_group',
  );
  late final _packageInfo = PackageInfo.fromPlatform();

  Future<void> _copy(String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    await showAppToast(context, message);
  }

  Future<void> _openQqGroup() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final opened = await _qqGroupChannel.invokeMethod<bool>(
          'openGroup',
          _qqGroup,
        );
        if (opened == true) return;
      } on MissingPluginException {
        // 当前平台没有群名片入口时，使用下方的复制操作。
      }
    }
    if (!mounted) return;
    await _copy(_qqGroup, '已复制群号，可在 QQ 搜索加入');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('关于青禾')),
      body: SafeArea(
        top: false,
        child: AppPageContent(
          child: ListView(
            key: const ValueKey('about-scroll'),
            padding: AppPageContent.padding,
            children: [
              const _AboutHero(),
              const SizedBox(height: AppSpace.lg),
              AppListGroup(
                title: '应用信息',
                children: [
                  FutureBuilder<PackageInfo>(
                    future: _packageInfo,
                    builder: (context, snapshot) {
                      final version = snapshot.data?.version ?? '';
                      final build = snapshot.data?.buildNumber ?? '';
                      return AppListRow(
                        icon: AppIcons.info,
                        title: '应用版本',
                        subtitle: version.isEmpty
                            ? (snapshot.connectionState == ConnectionState.done
                                  ? '无法读取版本'
                                  : '正在读取版本')
                            : build.isEmpty
                            ? version
                            : '$version（构建 $build）',
                        trailing: const SizedBox.shrink(),
                      );
                    },
                  ),
                  const AppListRow(
                    icon: AppIcons.user,
                    title: '作者',
                    subtitle: _author,
                    trailing: SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              AppListGroup(
                title: '项目与社区',
                children: [
                  AppListRow(
                    icon: AppIcons.code,
                    title: 'GitHub 仓库',
                    subtitle: 'QingheProject/Qinghe',
                    onTap: () => _copy(_repository, '已复制 GitHub 仓库链接'),
                    trailing: const Icon(AppIcons.copy, size: 18),
                  ),
                  AppListRow(
                    icon: AppIcons.chat,
                    title: 'QQ 交流群',
                    subtitle: _qqGroup,
                    onTap: _openQqGroup,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              const _AboutPrivacyNote(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 顶部品牌区：横向排布，节省纵向空间，突出品牌与定位。
class _AboutHero extends StatelessWidget {
  const _AboutHero();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return AppPanel(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const BrandMark(size: 64),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '青禾',
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '离线大学课表',
                  style: text.bodySmall?.copyWith(color: colors.inkMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  children: const [
                    AppTag(
                      label: '离线优先',
                      icon: AppIcons.offline,
                      tone: AppTagTone.accent,
                    ),
                    AppTag(label: '轻量专注', tone: AppTagTone.neutral),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutPrivacyNote extends StatelessWidget {
  const _AboutPrivacyNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      key: const ValueKey('about-privacy-note'),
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
              '青禾不收集账号与课表数据；课表、待办与图片只保存在本机。',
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
