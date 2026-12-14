import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 把图库选中的图片复制到应用目录，避免临时缓存被系统清理。
abstract final class ProfileImageStore {
  static Future<String> persist(
    String sourcePath, {
    required String prefix,
  }) async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/profile_images');
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    final extension = _extensionOf(sourcePath);
    final target = File(
      '${directory.path}/'
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    await File(sourcePath).copy(target.path);
    return target.path;
  }

  static String _extensionOf(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '.jpg';
    final extension = name.substring(dot).toLowerCase();
    return const {
          '.jpg',
          '.jpeg',
          '.png',
          '.webp',
          '.gif',
          '.bmp',
        }.contains(extension)
        ? extension
        : '.jpg';
  }
}
