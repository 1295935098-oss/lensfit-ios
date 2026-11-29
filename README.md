# 镜配 iOS 版

从 Android 版 `镜配v2.00.37.apk`（`com.lensfit.app`，Kotlin + Jetpack Compose）逆向移植的 iOS 实现，Flutter 编写，界面与交互对齐原版。

## 这个仓库是怎么来的

原 App 没有源码，只有一个 APK。做法是：

1. **反编译** — dex2jar 把 dex 转成 JVM class，jadx 反编译出可读 Java。
2. **数据提取** — 直接在自己的 JVM 上加载原 App 的数据类（`GearRepo`、`CamerasKt`、`LensesKt`…），用反射把器材库原样序列化成 JSON，避免手抄出错。
3. **逻辑移植** — 逐条对照 `Engine.java` 把适配算法（`evaluate`/`assessOptics`/`lensesFor` 等）、`SceneFitEngine`/`SceneLensEngine` 场景推荐、`Radar.kt` 六维雷达重写成 Dart。
4. **界面重写** — 配色（`LFPalette`）从字节码里的 ARGB 常量还原，界面用 Flutter Material 3 重建。

## 已提取的数据

| 数据 | 数量 |
|---|---|
| 机身 | 453 |
| 镜头 | 1556 |
| 卡口 | 19 |
| 转接环 | 53 |
| 增距镜 | 26 |
| 近摄转换器 | 1 |
| 锐度评测表 | 119 条 |
| 场景 | 12 种（含焦段区间、光圈要求、防抖/微距/追焦需求） |

全部打包在 `assets/data/gear.json`（约 1.27 MB），含中英文枚举字典、MTF 等级、像场面积、法兰距等。

## 已实现的页面

- **首页** — 机身/镜头两个入口、我的器材、按卡口找、工具入口
- **器材库** — 机身/镜头分页，搜索（支持中文品牌、卡口词、罗马数字后缀）、品牌筛选；作为选择器时「我的机身 / 我的镜头」置顶
- **机身详情 / 镜头详情** — 完整规格、画质说明、六维雷达图
- **适配结果** — 评分、结论、逐项判断（卡口/画幅/对焦/光圈/防抖/EXIF/画质）、转接环 / 增距镜 / 近摄转换器切换、替代建议
- **适配列表** — 「这台机身能装哪些镜头」「这支镜头能装哪些机身」，按分数排序
- **场景选镜** — 12 个题材多选，可绑定机身，按「合适场景数」排序
- **对比** — 镜头/机身两种模式，双雷达叠加 + 规格对照表
- **转接环目录** — 53 个方案，按卡口筛选，标注光圈/EXIF/防抖联动
- **品牌目录** — 机身/镜头品牌分组，点进去即按品牌过滤器材库
- **适配避坑指南** — 卡口/法兰距、电子触点、螺丝刀镜头、画幅与增距镜、买前自查清单（文案完整移植自原版）
- **关于** — 版本、收录数据统计、免责说明
- **我的** — 我的机身、我的镜头、收藏

深色模式、原版配色与图标均已还原。

## 构建前自检

`ash
python3 tool/preflight.py
`

检查 pubspec、资源体积、Info.plist、pbxproj 结构、AppIcon 全部尺寸、工作流完整性、Dart 相对 import——CI 里会先跑它，任何一项不过就直接失败，不用等编译到一半才发现。

## 目录结构

```
lib/
  models.dart     数据模型 + 枚举元数据（对应原 data/ 包）
  engine.dart     适配引擎（对应 logic/Engine.kt，逐条移植）
  scene.dart      场景匹配（SceneFitEngine / SceneLensEngine）
  radar.dart      六维雷达（Radar.kt）
  repo.dart       检索 / 品牌排序 / 收藏与我的器材
  app.dart        全局状态
  ui/             首页、器材库、详情、适配结果、场景选镜、对比、转接环、我的、雷达图
assets/data/gear.json
test/
  engine_test.dart   逻辑测试（10 项，CI 跑）
  data_test.dart     数据完整性测试（8 项，CI 跑）
  golden_test.dart   界面截图测试（13 张，Windows 本地跑，用于视觉校验）
  smoke_test.dart    启动冒烟
```

## 本地开发

```bash
flutter pub get
flutter analyze
flutter test test/engine_test.dart                  # 逻辑
flutter test test/golden_test.dart --update-goldens # 生成界面截图到 test/goldens/
```

出 IPA 的步骤与报错见 [docs/BUILD.md](docs/BUILD.md)，装机与签名排错见 [docs/INSTALL.md](docs/INSTALL.md)。

## 出 IPA（无需 Mac）

推到 GitHub 后，`.github/workflows/ios-unsigned.yml` 会：

1. 在 macOS runner 上 `flutter build ios --release --no-codesign`
2. 把 `Runner.app` 打成 `Payload/` 并压缩成 **未签名 IPA**
3. 作为 artifact 上传（30 天）

在 Actions 里下载 `LensFit-unsigned-ipa` 即可。

## 用爱思助手自签安装

1. Windows 上打开爱思助手，连上 iPhone，信任设备。
2. 「应用」→ 我的设备 → 导入 IPA，选择下载的 `LensFit-unsigned.ipa`。
3. 爱思助手会提示未签名，选择「IPA 签名」用你的 Apple ID 签名（也可先到「工具箱 → IPA 签名」签好再安装）。
4. 签好后安装。首次打开若提示「不受信任的开发者」，去 设置 → 通用 → VPN 与设备管理 里信任该描述文件。
5. 免费 Apple ID 签名的 App **7 天过期**，过期后重签一次即可；付费开发者账号签名为 1 年。

> 装机要求：iOS 13+。App 完全离线，不联网、不申请任何权限。

## 已知差异

- 原版的 APK 自更新（gitee version.json + 安装包权限）在 iOS 上不存在，已去掉。
- 机身雷达的「价格友好」按画幅分组近似（原版按机身形态分组），其余口径一致。
- 原版的选镜向导（Picker）、关于页（About）暂未移植。
- 收藏与「我的器材」改用 `shared_preferences` 持久化，数据不跨平台迁移。

## 版权

器材数据、文案与算法逻辑均来自你自己的 Android 版「镜配」。
