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
