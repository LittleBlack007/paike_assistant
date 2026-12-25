# 排课助手 App（Flutter）

依据 `产品需求文档（PRD）.docx` 与 `排课助手App交互原型 (1).html` 实现的机构老师月度排课管理工具，覆盖原型全部 12 屏，数据纯本地离线存储（SQLite）。
![img_1.png](img_1.png)
![img_2.png](img_2.png)
![img_3.png](img_3.png)
## 环境要求
- Flutter 3.24+ / Dart 3.3+
- Android SDK（Android 10+）或 macOS + Xcode（iOS 14+）

## 运行
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## 目录
- `lib/models` 数据模型
- `lib/data` SQLite 数据库、仓储、首次运行种子数据
- `lib/services` 排课算法（批量/复制/冲突/统计）与导出
- `lib/state` Riverpod Provider
- `lib/router` go_router 四 Tab 路由
- `lib/widgets` 通用组件与月历
- `lib/screens` 12 个功能页面
