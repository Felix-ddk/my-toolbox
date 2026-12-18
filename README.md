# 我的工具箱（My Toolsbag）

一个基于 Flutter 开发的 Android 个人工具箱应用，将日常纸质/备忘录式模板程序化，集成了**记账助手、阅读助手、早起日记、愿景板、英语学习**五大功能，数据全部存储在手机本地。

- 技术栈：Flutter / Dart、Material 3、sqflite（SQLite）
- 平台：Android（单平台）
- 版本：0.1.1+2（正式签名 Release 包见 `我的工具箱_v0.1.1_正式版.apk`）
- 语言环境：简体中文（含中文日历/日期选择器）

## 项目截图

| 记账功能页 | 笔记功能页 | 日记功能页 |
| --- | --- | --- |
| ![记账功能页](docs/screenshots/记账功能页.jpg) | ![笔记功能页](docs/screenshots/笔记功能页.jpg) | ![日记功能页](docs/screenshots/日记功能页.jpg) |

> 更完整的作品集介绍（项目概述、技术亮点、开发过程与体现的能力）见 [项目说明.md](项目说明.md)。

## 功能一览

| 功能 | 说明 |
| --- | --- |
| 记账助手 | 按日记录消费，支持微信/银行双渠道，日页汇总 + 本月累计，记录可删除并同步扣减 |
| 阅读助手 | 新建读书笔记自动生成 7 个复盘问题，问题可增删，支持"想说的话"自由记录，防抖自动保存 |
| 早起日记 | 一天一页，内置 100 句励志名言每日随机展示，周最高目标、周总结、年度总结三大模板 |
| 愿景板 | 10 维度愿景管理 + 半年自我评价（1-10 分滑块）→ 手写 CustomPaint 雷达图，评价历史可回看 |
| 英语学习 | 一天一页英语笔记（今日单词/句子/段落），大文本框防抖自动保存 |

## 架构设计

- **分层解耦**：路由 / 页面组件 / 公共组件 / 工具 / 样式全局分离，页面之间无耦合
- **功能注册表**：底部 Tab 与侧边抽屉共用一份配置（`lib/core/config/features.dart`），新增功能 = 添加一条配置 + 一个页面文件，无需修改任何导航代码
- **全局样式变量**：颜色、间距、圆角、字体层级、阴影统一集中在 `lib/core/theme/app_theme.dart`，改 UI 只改一处
- **本地数据层**：每个功能独立 SQLite 库（sqflite），内置幂等建表迁移（`CREATE TABLE IF NOT EXISTS` + 缺失列自动补），老用户升级无需清数据
- **导航**：底部固定 4 个核心 Tab + 页面左右滑动切换，全部功能收纳在侧边抽屉，抽屉跳转与 Tab 高亮联动

## 目录结构

```
lib/
├─ main.dart                    入口：MaterialApp（中文 locale、主题、路由）
├─ core/
│  ├─ theme/app_theme.dart      全局样式变量（唯一样式源）
│  ├─ config/features.dart      功能注册表（唯一入口：加功能=加一条配置）
│  ├─ home/home_shell.dart      主壳：底部 Tab + PageView + 侧边抽屉
│  ├─ router/app_router.dart    路由
│  ├─ utils/week_utils.dart     周序号工具（周一起始、周日结束，跨年安全）
│  └─ widgets/                  公共组件：AppCard / AppButton / EmptyState / 确认弹窗
└─ features/
   ├─ expense/   记账助手
   ├─ diary/     早起日记（含周/年总结、周目标）
   ├─ reading/   阅读助手
   ├─ vision/    愿景板（含雷达图）
   └─ english/   英语学习
```

## 运行与构建

```bash
# 环境要求：Flutter SDK（本机 D:\flutter）
flutter pub get
flutter run                      # 连接设备/模拟器调试运行

# 构建 debug / release APK
flutter build apk --debug
flutter build apk --release
```

> 说明：为保护隐私，作品集版本已移除 Android 签名密钥（`key.properties`、`*.jks`）与本地环境配置（`local.properties`）。移除后 release 构建会自动回退使用 debug 签名，`flutter run` / debug 包不受影响。

## 文档

- `开发进度.md`：完整开发过程记录（里程碑 M3–M7，含功能验证、踩坑修复）
- `软件架构设计.docx`：整体框架与代码架构规范
- `全局设计.docx`：产品需求与交互设计
