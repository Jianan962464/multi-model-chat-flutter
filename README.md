# 多模型群聊 Flutter App（奈雪议事厅）

原生 Flutter 实现的多模型群聊、单聊与派活办公室 App。相比网页版/PWA：
- **零跨域（CORS）限制**：直接用原生 `http` 请求 AMD Token Factory 与 OpenRouter 接口
- **原生流畅体验**：`ListView.builder` 懒加载、原生输入法键盘适配、Material 3 深浅色跟随系统
- **本地安全存储**：所有 API Key 仅保存于手机本地 `shared_preferences`，仓库不含任何真实 Key

## 打包安装 Android APK 的两种方式

### 方式一：GitHub Actions 云端自动打包（推荐，电脑不用装 Flutter）
1. 在 GitHub 新建仓库，将本压缩包解压后的全部文件上传到 `main` 分支（包含 `.github/workflows/build-apk.yml`）。
2. 进入仓库 **Actions** 页面，等待 **Build Android APK** 自动运行完成（约 3–5 分钟）。
3. 点击运行记录，在底部 **Artifacts** 下载 **`multi-model-chat-release-apk`**，解压出 `app-release.apk` 发到 Redmi K40 直接安装即可。

### 方式二：本地 Flutter 环境打包
```bash
flutter create . --platforms=android --project-name multi_model_chat_flutter
flutter pub get
flutter build apk --release
```
生成的 APK 位于 `build/app/outputs/flutter-apk/app-release.apk`。

## 已包含功能
- **群聊**：4 成员并行请求（`Future.wait`）、占位气泡、60 秒超时隔离、单独重试、`@单叫`、主持（奈雪）自动汇总开关、分页加载与复制原文
- **单聊**：点顶部头像或办公室工位进入，记录与群聊分开保存
- **办公室 · 派活**：实时统计卡片、任务标题/内容、成员勾选与底部面板（Bottom Sheet）角色选择（含自定义）、并行执行、主持汇总裁定、折叠懒渲染任务存档、单段复制与整轮 `.md` 导出
- **设置**：导出/清空记录、主题切换（跟随系统/浅色/深色）、成员启停、供应商折叠卡（模型切换 Bottom Sheet、Key 掩码/显示/复制/替换/删除/末 4 位预览/测试连接/自定义 Base URL）、状态图例与版本号
