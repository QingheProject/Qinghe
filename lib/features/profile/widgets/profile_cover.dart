import 'dart:io';

import 'package:flutter/material.dart';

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
    );
    if (imagePath.isEmpty) return fallback;
    return Image.file(
      File(imagePath),
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
