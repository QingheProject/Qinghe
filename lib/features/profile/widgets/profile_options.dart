/// 个人信息里可选择的年级与专业。
abstract final class ProfileOptions {
  static const grades = <String>[
    '大一',
    '大二',
    '大三',
    '大四',
    '大五',
    '研一',
    '研二',
    '研三',
  ];

  /// 专业按拼音首字母分组，组内按名称排序展示。
  static const majors = <ProfileMajor>[
    ProfileMajor('城乡规划', 'C'),
    ProfileMajor('电子信息工程', 'D'),
    ProfileMajor('法学', 'F'),
    ProfileMajor('工商管理', 'G'),
    ProfileMajor('汉语言文学', 'H'),
    ProfileMajor('护理学', 'H'),
    ProfileMajor('化学', 'H'),
    ProfileMajor('环境设计', 'H'),
    ProfileMajor('计算机科学与技术', 'J'),
    ProfileMajor('机械设计制造及其自动化', 'J'),
    ProfileMajor('建筑学', 'J'),
    ProfileMajor('教育学', 'J'),
    ProfileMajor('金融学', 'J'),
    ProfileMajor('经济学', 'J'),
    ProfileMajor('口腔医学', 'K'),
    ProfileMajor('会计学', 'K'),
    ProfileMajor('临床医学', 'L'),
    ProfileMajor('其他', 'Q'),
    ProfileMajor('人工智能', 'R'),
    ProfileMajor('软件工程', 'R'),
    ProfileMajor('市场营销', 'S'),
    ProfileMajor('数据科学与大数据技术', 'S'),
    ProfileMajor('数学与应用数学', 'S'),
    ProfileMajor('视觉传达设计', 'S'),
    ProfileMajor('通信工程', 'T'),
    ProfileMajor('土木工程', 'T'),
    ProfileMajor('网络工程', 'W'),
    ProfileMajor('物理学', 'W'),
    ProfileMajor('心理学', 'X'),
    ProfileMajor('行政管理', 'X'),
    ProfileMajor('信息安全', 'X'),
    ProfileMajor('药学', 'Y'),
    ProfileMajor('英语', 'Y'),
    ProfileMajor('自动化', 'Z'),
    ProfileMajor('中医学', 'Z'),
  ];
}

class ProfileMajor {
  const ProfileMajor(this.name, this.initial);

  final String name;
  final String initial;
}
