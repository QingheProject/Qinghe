import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('资料、年级、头像与背景分别持久化，重新加载后保持', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = StudentProfileController();
    await controller.load();

    expect(controller.school, isEmpty);
    expect(controller.nickname, isEmpty);
    expect(controller.grade, isEmpty);
    expect(controller.avatarIcon, 0);
    expect(controller.avatarColor, 0);
    expect(controller.backgroundIndex, 0);

    await controller.save(school: '示例大学', nickname: '小禾', grade: '2024级');
    await controller.saveAvatar(icon: 3, color: 4);
    await controller.saveBackground(2);

    final reloaded = StudentProfileController();
    await reloaded.load();
    expect(reloaded.school, '示例大学');
    expect(reloaded.nickname, '小禾');
    expect(reloaded.grade, '2024级');
    expect(reloaded.avatarIcon, 3);
    expect(reloaded.avatarColor, 4);
    expect(reloaded.backgroundIndex, 2);
  });

  test('旧资料缺少年级、头像与背景时使用默认值', () async {
    SharedPreferences.setMockInitialValues({
      'student_profile_v1': ['示例大学', '小禾'],
    });
    final controller = StudentProfileController();
    await controller.load();

    expect(controller.nickname, '小禾');
    expect(controller.grade, isEmpty);
    expect(controller.avatarIcon, 0);
    expect(controller.avatarColor, 0);
    expect(controller.backgroundIndex, 0);
  });

  test('只改学校昵称时保留已经填写的年级', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = StudentProfileController();
    await controller.load();
    await controller.save(school: '示例大学', nickname: '小禾', grade: '2024级');

    await controller.save(school: '另一所大学', nickname: '小禾');
    expect(controller.grade, '2024级');
  });

  test('图库头像与背景图片路径持久化，并可清空回退到内置样式', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = StudentProfileController();
    await controller.load();
    expect(controller.avatarImagePath, isEmpty);
    expect(controller.backgroundImagePath, isEmpty);

    await controller.saveAvatarImage('/data/profile_images/avatar_1.jpg');
    await controller.saveBackgroundImage('/data/profile_images/bg_1.png');
    final reloaded = StudentProfileController();
    await reloaded.load();
    expect(reloaded.avatarImagePath, '/data/profile_images/avatar_1.jpg');
    expect(reloaded.backgroundImagePath, '/data/profile_images/bg_1.png');

    await reloaded.saveAvatarImage(null);
    await reloaded.saveBackgroundImage('');
    final cleared = StudentProfileController();
    await cleared.load();
    expect(cleared.avatarImagePath, isEmpty);
    expect(cleared.backgroundImagePath, isEmpty);
  });
}
