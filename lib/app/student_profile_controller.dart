import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudentProfileController extends GetxService {
  static const _key = 'student_profile_v1';
  static const _backgroundKey = 'student_profile_background_v1';
  static const _avatarImageKey = 'student_profile_avatar_image_v1';
  static const _backgroundImageKey = 'student_profile_background_image_v1';
  final _profile = const (school: '', nickname: '', grade: '', major: '').obs;
  final _background = 0.obs;
  final _avatarImage = ''.obs;
  final _backgroundImage = ''.obs;

  String get school => _profile.value.school;
  String get nickname => _profile.value.nickname;
  String get grade => _profile.value.grade;
  String get major => _profile.value.major;

  /// 个人主页背景图索引，对应 `ProfileCover.assets`。
  int get backgroundIndex => _background.value;

  /// 从图库选择的自定义头像路径；为空时使用内置图形头像。
  String get avatarImagePath => _avatarImage.value;

  /// 从图库选择的自定义背景路径；为空时使用内置背景图。
  String get backgroundImagePath => _backgroundImage.value;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final fields = preferences.getStringList(_key);
    if (fields != null && fields.length >= 2) {
      _profile.value = (
        school: fields[0],
        nickname: fields[1],
        grade: fields.length >= 3 ? fields[2] : '',
        major: fields.length >= 4 ? fields[3] : '',
      );
    }
    final background = preferences.getInt(_backgroundKey);
    if (background != null && background >= 0) {
      _background.value = background;
    }
    _avatarImage.value = preferences.getString(_avatarImageKey) ?? '';
    _backgroundImage.value = preferences.getString(_backgroundImageKey) ?? '';
  }

  Future<void> save({
    required String school,
    required String nickname,
    String? grade,
    String? major,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final nextGrade = grade ?? _profile.value.grade;
    final nextMajor = major ?? _profile.value.major;
    final saved = await preferences.setStringList(_key, [
      school,
      nickname,
      nextGrade,
      nextMajor,
    ]);
    if (!saved) throw const FormatException('个人信息保存失败，请重试。');
    _profile.value = (
      school: school,
      nickname: nickname,
      grade: nextGrade,
      major: nextMajor,
    );
  }

  Future<void> saveBackground(int index) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setInt(_backgroundKey, index);
    if (!saved) throw const FormatException('背景保存失败，请重试。');
    _background.value = index;
  }

  Future<void> saveAvatarImage(String? path) async {
    await _saveImagePath(
      key: _avatarImageKey,
      path: path,
      target: _avatarImage,
      failure: '头像保存失败，请重试。',
    );
  }

  Future<void> saveBackgroundImage(String? path) async {
    await _saveImagePath(
      key: _backgroundImageKey,
      path: path,
      target: _backgroundImage,
      failure: '背景保存失败，请重试。',
    );
  }

  Future<void> _saveImagePath({
    required String key,
    required String? path,
    required RxString target,
    required String failure,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final value = path?.trim() ?? '';
    final saved = value.isEmpty
        ? !preferences.containsKey(key) || await preferences.remove(key)
        : await preferences.setString(key, value);
    if (!saved) throw FormatException(failure);
    target.value = value;
  }
}
