<p align="center">
  <img src="docs/screenshots/icon.png" width="112" height="112" alt="青禾图标" />
</p>

<h1 align="center">青禾 QingheApp</h1>

<p align="center">面向大学生的离线课表应用 · Flutter + GetX · Android / Windows / Linux</p>

<p align="center">
  <a href="https://github.com/QingheProject/Qinghe/actions/workflows/ci.yml">
    <img src="https://github.com/QingheProject/Qinghe/actions/workflows/ci.yml/badge.svg" alt="CI" />
  </a>
</p>

青禾是一款把「每天看课表」这件事做到位的离线应用：打开就能看到今天、本周的课程与考试；界面简洁、动效克制、没有广告；数据全部保存在本机，不需要注册账号。

## 界面预览

| 周课表 | 日课表 | 我的 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/schedule-week.jpg" width="260" alt="周课表" /> | <img src="docs/screenshots/schedule-day.jpg" width="260" alt="日课表" /> | <img src="docs/screenshots/profile.jpg" width="260" alt="我的" /> |

## 功能特性

### 课表
- **周视图 / 日视图**：周视图左右滑动翻周；日视图是一整学期的纵向时间线，没课的日子用虚线连着。
- **多份课表**：点顶部的课表名即可切换，课表管理里可以重命名、删除和新建。
- **回到本周 / 回到今天**：不在本周（今天）时标题旁会出现回位按钮，点了立刻回去。
- **快速添加**：点课表空白格放一个加号，再点一次进入新增课程；已有课程支持调课与补课。
- **课程详情**：点课程卡片查看节次、地点、教师等信息。

### 首页
- 今日课程与考试排成一条时间线，有没有课一眼看清；
- 「学业概览」显示绩点与学分；
- 可选的「课程节奏」热力表（在外观设置里打开）。

### 待办
- 按日期组织，也支持「无日期」；
- 可以设置时间、标记重要；
- 勾选完成有划线动画与轻微震动；左滑出现编辑 / 删除按钮。

### 导入与分享
- **教务系统**：已适配的学校可以直接读取课表、考试与成绩；
- **粘贴 JSON**：通用导入方式，内置模板；
- **扫码导入 / 课表二维码**：生成当前课表的二维码，另一台设备扫码即可导入。

### 外观与提醒
- 主题：跟随系统 / 浅色 / 深色；
- 底栏：「悬浮 / 贴底」两种样式，以及「弹性 / 标准」切换动画；
- 课表外观：配色方案、卡片宽度 / 圆角 / 透明度 / 边框 / 顶线、地点与教师的显示、节次时间、当前时间线、网格线、周末列等；
- 课程提醒：上课提醒与考试提醒，可自定义提前时间。

### 桌面
- Android 桌面小组件：今日课程、本周课程；
- Windows / Linux 桌面端：窗口管理与桌面标题栏适配。

### 离线
- 所有数据保存在本机（`shared_preferences`），不依赖网络与账号。

## 技术栈

- Flutter `3.35.3`（stable），Dart SDK `^3.9.2`
- 状态管理与路由：GetX
- 本地存储：`shared_preferences`
- 通知：`flutter_local_notifications` + `timezone`
- 二维码：`qr_flutter`（生成）、`mobile_scanner`（扫描）
- 桌面端：`window_manager`、`webview_windows`
- 图标：`font_awesome_flutter`

## 开发命令

```bash
flutter pub get            # 安装依赖
dart format lib test       # 格式化代码
flutter analyze            # 静态分析
flutter test               # 运行测试
flutter run -d <设备标识>   # 在设备上调试运行
```

打包：

```bash
flutter build apk --release     # Android（目前沿用 debug 签名，仅供内部安装）
flutter build windows           # 需在 Windows 上（也可用 .\tool\build_windows.ps1）
flutter build linux             # 需在 Linux 上
```

各平台的构建环境要求见 [docs/BUILD.md](docs/BUILD.md)。

## 目录结构

| 目录 | 说明 |
| --- | --- |
| `lib/app` | 主题、通用组件（抽屉、面板、列表行、按钮）、路由与全局控制器 |
| `lib/data` | 课表、待办、成绩等模型，本地仓库与导入解析 |
| `lib/features` | 按功能划分的页面：首页、课表、待办、我的、导入、二维码等 |
| `lib/services` | 通知排期、桌面小组件同步等平台集成 |
| `test` | 与 `lib` 对应的单元测试和组件测试 |
| `docs` | 产品、设计、构建、通知文档与截图 |
| `android` / `windows` / `linux` | 各平台工程 |

## 持续集成

`.github/workflows/ci.yml` 在推送到 `main` 和提交 PR 时运行：

- **格式、静态分析与测试**：`dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、`flutter test`。
- **构建 Android 安装包**：仅 `main` 分支通过上述检查后触发，产出 `app-release.apk` 并保留 14 天。

CI 固定 Flutter `3.35.3`，与本地开发版本一致；升级时同步修改 workflow 里的 `FLUTTER_VERSION`。

## 文档

| 文档 | 内容 |
| --- | --- |
| [docs/PROJECT.md](docs/PROJECT.md) | 产品定位、需求范围与验收标准 |
| [docs/DESIGN.md](docs/DESIGN.md) | 页面交互、领域模型与数据流 |
| [docs/BUILD.md](docs/BUILD.md) | 三端构建环境与构建脚本 |
| [docs/NOTIFICATIONS.md](docs/NOTIFICATIONS.md) | 上课提醒、实时通知与厂商适配说明 |
| [changelog.md](changelog.md) | 已经完成的变更记录 |
| [AGENTS.md](AGENTS.md) | 贡献流程、代码与提交规范 |

## 贡献

1. 跑通 `flutter pub get`、`dart format lib test`、`flutter analyze`、`flutter test`；
2. 提交信息保持单行，格式 `type(scope): subject`（例如 `feat(schedule): ...`）；
3. 详细规范见 [AGENTS.md](AGENTS.md)。
