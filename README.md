# 排课 App

排课是一款面向机构老师的月度排课管理应用。课程、学生和排课数据默认保存在本机 SQLite 数据库中，支持离线使用。

项目依据产品需求文档和交互原型实现，当前包含日历、学生、课程模板、统计和设置等功能。

![日历页面](img_1.png)
![学生页面](img_2.png)
![课程页面](img_3.png)

## 功能说明

### 排课日历

- 按月查看课程和学生安排
- 上一个月、下一个月切换
- 点击日期查看当天完整课表
- 从日历、当天课表或课程模板新增排课
- 长按课程快速删除
- 按课程模板筛选当月课程
- 查看当月课程数量和月度统计入口

### 学生管理

- 新增、编辑和删除学生
- 搜索学生姓名
- 通过分组筛选学生
- 查看学生本月课程数量
- 在学生详情中维护备注和默认信息
- 支持从右向左滑动删除并二次确认

### 课程模板

- 新增、编辑和删除课程模板
- 配置课程名称、时间、地点、颜色和默认学生
- 支持按星期重复排课
- 支持指定日期排课
- 支持课程模板分组
- 编辑模板时可选择同步更新本月排课
- 删除模板时可选择是否同时移除本月生成的课程

### 批量排课与复制上月

- 根据课程模板生成整月排课预览
- 生成前检查模板之间的时间冲突
- 对已有课程提供跳过或覆盖策略
- 复制上月课程到当前月份
- 自动跳过已删除模板和不适合复制的指定日期模板
- 覆盖操作使用数据库事务，避免中途失败造成半完成数据

### 课程详情与统计

- 编辑课程时间、地点、学生和备注
- 支持整节取消并保留统计记录
- 查看当月总课次、取消课次、课程排行和学生排行
- 导出当月 CSV 和 Excel 文件
- 生成全部数据 JSON 备份
- 从 JSON 备份恢复本机数据

### 交互与视觉

- iOS 风格底部 Tab 导航
- Cupertino 风格图标和日期、时间选择器
- 半透明玻璃背景、模糊导航栏和卡片
- 页面切换保留滑入动画，旧页面在过渡期间动态模糊
- 底部弹窗支持拖拽关闭、关闭按钮和安全区适配
- 表单滚动时自动收起键盘
- 删除和恢复操作使用二次确认

## 技术栈

- Flutter 3.24 及以上
- Dart 3.3 及以上
- Riverpod 负责状态管理
- go_router 负责路由和四个底部 Tab 分支
- sqflite 负责本地 SQLite 数据库
- shared_preferences 负责老师资料和应用设置
- share_plus 负责文件分享
- file_picker 负责备份文件选择
- cupertino_icons 提供 iOS 风格图标字体

## 环境要求

- Flutter 3.24 或更高版本
- Dart 3.3 或更高版本
- Android Studio 或 Android SDK
- Android 10 或更高版本用于 Android 调试
- macOS 和 Xcode 仅用于 iOS 构建

当前仓库包含 Android 工程，没有 `ios/` Runner 目录。需要发布 iOS 时，应在 macOS 环境补齐 iOS 工程、Bundle Identifier、签名和 App Store 配置。

## 项目结构

```text
lib/
├── app.dart                 应用入口和全局主题
├── main.dart                Flutter 启动入口
├── models/                  学生、课程、模板和分组模型
├── data/                    SQLite 数据库和仓储层
├── services/                排课算法、统计、CSV、Excel 和备份导出
├── state/                   Riverpod Provider 和设置状态
├── router/                  go_router 路由和底部 Tab Shell
├── theme/                   颜色、主题和 AppIcons 图标规范
├── widgets/                 通用组件、日历、课程列表和表单控件
└── screens/                 日历、学生、模板、统计和设置页面

test/
├── form_widgets_test.dart
├── schedule_service_test.dart
└── settings_notifier_test.dart
```

## 开发流程

### 获取代码

```bash
git clone https://github.com/LittleBlack007/paike_assistant.git
cd paike_assistant
```

### 安装依赖

```bash
flutter pub get
```

### 查看设备

```bash
flutter devices
```

### 启动调试

使用默认设备启动应用。

```bash
flutter run
```

指定 Android 设备启动应用。

```bash
flutter run -d <device-id>
```

调试过程中可以使用 Flutter 热重载。保存 Dart 文件后按 `r`，需要重新启动状态时按 `R`。

### 代码检查

```bash
dart format lib test
flutter analyze
```

### 运行测试

```bash
flutter test
```

当前测试覆盖表单交互、学生和课程分组、排课冲突、复制上月、统计计算、时间容错和设置保存竞态。

## Android 打包流程

### Debug APK

用于本地安装和功能验收。

```bash
flutter build apk --debug
```

输出文件位于 `build/app/outputs/flutter-apk/app-debug.apk`。

也可以直接安装到连接的设备。

```bash
flutter install -d <device-id>
```

### Release APK

发布前先确认版本号。版本号位于 `pubspec.yaml`。

```yaml
version: 1.0.1+2
```

然后执行构建。

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Release APK 位于 `build/app/outputs/flutter-apk/app-release.apk`。

### Google Play App Bundle

Google Play 推荐上传 AAB 文件。

```bash
flutter build appbundle --release
```

输出文件位于 `build/app/outputs/bundle/release/app-release.aab`。

### 发布签名

当前 `android/app/build.gradle.kts` 的 release 构建仍使用 debug signing config。正式发布前必须改为自己的 release keystore。

建议流程如下。

1. 创建并妥善保存 release keystore
2. 在 `android/key.properties` 保存签名配置
3. 在 `android/app/build.gradle.kts` 增加 release signing config
4. 将 `key.properties` 和 keystore 加入本机安全管理，不要提交到 Git
5. 重新执行 `flutter build apk --release` 或 `flutter build appbundle --release`
6. 在至少一台真实 Android 设备上安装并验收
7. 再上传 APK 或 AAB 到发布平台

签名文件示例可以按 Android 官方文档配置。密钥密码不应写入 README、源码或 CI 日志。

## 版本发布检查清单

- 修改 `pubspec.yaml` 中的版本号
- 确认应用名称为「排课」
- 确认 Android applicationId 为 `com.paike.paike_assistant`
- 执行 `dart format lib test`
- 执行 `flutter analyze`
- 执行 `flutter test`
- 使用 release keystore 构建正式包
- 在真实设备检查启动图标、底部 Tab、表单、日期时间选择器和返回流程
- 检查批量排课和复制上月的冲突策略
- 检查 CSV、Excel 和 JSON 备份导出
- 检查从 JSON 备份恢复数据
- 保存构建产物和版本变更记录

## 数据和备份

应用数据默认保存在设备本地，不会自动上传云端。卸载应用可能导致本机数据丢失，建议定期从「我的」页面导出 JSON 备份。

恢复备份会覆盖本机现有的学生、课程模板、分组和排课数据。恢复前应先导出当前数据备份。

## 常见问题

### 修改依赖后构建异常

依次执行以下命令清理缓存并重新获取依赖。

```bash
flutter clean
flutter pub get
flutter analyze
```

### 设备没有出现在列表中

确认 Android Studio 已安装对应 SDK，设备已经打开 USB 调试，或模拟器已经启动。

```bash
flutter doctor
flutter devices
```

### Release 包无法安装或上架

检查 applicationId、版本号、签名配置和目标平台要求。正式包不能继续使用 debug signing config。

### iOS 构建缺少工程

当前仓库没有 `ios/` 目录。需要在 macOS 上补齐 iOS 工程，并配置开发者账号、Bundle Identifier、证书、Provisioning Profile 和 App Store Connect 信息。

## 设计与实现约定

- 页面颜色统一使用 `AppColors`
- 界面图标统一使用 `AppIcons`
- 页面跳转优先使用 `context.push`
- 返回操作优先使用 `popOrGo`
- 批量写入和覆盖操作使用数据库事务
- 用户可见的破坏性操作必须提供确认
- 修改排课算法后应同步补充单元测试
