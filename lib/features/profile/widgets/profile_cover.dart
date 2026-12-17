import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';

/// 我的页面可选的背景图。
abstract final class ProfileCover {
  static const assets = <String>[
    'assets/images/profile_cover_qinghe.png',
    'assets/images/profile_cover_dawn.png',
    'assets/images/profile_cover_night.png',
  ];

  static const labels = <String>['青禾晨光', '晚霞', '夜航'];

  static String assetOf(int index) => assets[index % assets.length];

  static String labelOf(int index) => labels[index % labels.length];
}

/// 显示内置或图库选择的自定义背景，图片失效时回退到内置背景。
class ProfileCoverImage extends StatelessWidget {
  const ProfileCoverImage({
    required this.backgroundIndex,
    this.imagePath = '',
    this.fit = BoxFit.cover,
    super.key,
  });

  final int backgroundIndex;
  final String imagePath;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(
      ProfileCover.assetOf(backgroundIndex),
      fit: fit,
      // 换图时先保留旧图，避免先白一下再淡入。
      gaplessPlayback: true,
    );
    if (imagePath.isEmpty) return fallback;
    return Image.file(
      File(imagePath),
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// 主界面挂载后先解码「我的」页背景图，第一次切到该页时不会再白一下。
class ProfileCoverPrecache extends StatefulWidget {
  const ProfileCoverPrecache({required this.child, super.key});

  final Widget child;

  @override
  State<ProfileCoverPrecache> createState() => _ProfileCoverPrecacheState();
}

class _ProfileCoverPrecacheState extends State<ProfileCoverPrecache> {
  bool _warmed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_warmed) return;
    _warmed = true;
    final profile = Get.find<StudentProfileController>();
    precacheProfileCover(
      context,
      backgroundIndex: profile.backgroundIndex,
      imagePath: profile.backgroundImagePath,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 预热「我的」页背景图：解码一次放进图片缓存，之后取用就是现成的。
void precacheProfileCover(
  BuildContext context, {
  required int backgroundIndex,
  required String imagePath,
}) {
  final ImageProvider provider = imagePath.isEmpty
      ? AssetImage(ProfileCover.assetOf(backgroundIndex))
      : FileImage(File(imagePath));
  precacheImage(provider, context, onError: (_, _) {});
}
