# 青禾 QingheApp

[![CI](https://github.com/QingheProject/Qinghe/actions/workflows/ci.yml/badge.svg)](https://github.com/QingheProject/Qinghe/actions/workflows/ci.yml)

面向大学生的**离线课表**应用：Flutter + GetX 开发，目标平台 Android、Windows 和 Linux。
界面简洁、没有广告，数据全部保存在本机，不需要登录。

<p align="center">
  <img src="docs/screenshots/schedule-week.jpg" width="30%" alt="周课表" />
  <img src="docs/screenshots/schedule-day.jpg" width="30%" alt="日课表" />
  <img src="docs/screenshots/profile.jpg" width="30%" alt="我的" />
</p>

## 功能

- **课表**：周视图（左右滑动翻周）与日视图（整学期时间线）；顶部可切换多份课表，不在本周 / 今天时出现「回到本周 / 回到今天」；点空白格直接新增课程，支持调课与补课。
- **课表外观**：配色方案、卡片宽度 / 圆角 / 透明度 / 边框、显示地点与教师、节次时间与排版、当前时间线、网格线、周末列等。
- **首页**：今日课程与考试时间线、「学业概览」（绩点与学分），打开开关后显示课程节奏热力表。
- **待办**：按天或无日期的待办，支持时间、重要标记；完成时有划线动画与震动反馈，左滑可编辑 / 删除。
- **导入与分享**：教务系统导入（含成绩）、粘贴 JSON、扫码导入；可生成课表二维码分享到另一台设备。
- **提醒**：上课提醒与考试提醒，可自定义提前时间。
- **外观**：主题跟随系统 / 浅色 / 深色，底栏悬浮 / 贴底样式与切换动画。
- **桌面**：Android 桌面小组件展示今日课程；Windows / Linux 桌面端适配。
- **离线**：数据全部保存在本机，不依赖账号与网络。

## 开发命令

环境：Flutter `3.35.3`（stable）。三端构建环境与 Windows VS2026 脚本见 [docs/BUILD.md](docs/BUILD.md)。

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run -d <设备标识>
```

构建安装包：

```bash
flutter build apk --release   # Android
flutter build windows         # 需在 Windows 上
flutter build linux           # 需在 Linux 上
```

## 目录结构

```
lib/
  app/        主题、通用组件、路由与全局控制器
  data/       课表、待办、成绩等模型与本地仓库、导入解析
  features/   按功能划分的页面：首页、课表、待办、我的、导入等
  services/   通知排期、课程小组件与平台集成
test/         单元测试与组件测试，目录结构与 lib 对应
assets/       随应用打包的图片等资源
docs/         产品、设计、构建、通知文档与截图
```

## 持续集成

`.github/workflows/ci.yml` 在推送到 `main` 和提交 PR 时运行：

- **格式、静态分析与测试**：`dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、`flutter test`。
- **构建 Android 安装包**：仅 `main` 分支通过上述检查后触发，产出 `app-release.apk` 并保留 14 天。

CI 固定 Flutter `3.35.3`，与本地开发版本一致；升级时同步修改 workflow 里的 `FLUTTER_VERSION`。

## 文档

- [docs/PROJECT.md](docs/PROJECT.md)：产品定位、需求范围与验收标准
- [docs/DESIGN.md](docs/DESIGN.md)：页面交互、领域模型与数据流
- [docs/BUILD.md](docs/BUILD.md)：三端构建环境
- [docs/NOTIFICATIONS.md](docs/NOTIFICATIONS.md)：通知实现说明
- [changelog.md](changelog.md)：已经完成的变更记录
