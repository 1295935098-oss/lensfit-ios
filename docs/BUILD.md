# 打 IPA 与装机

本工程在 Windows 上开发验证（静态分析 + 单元测试 + 截图测试），但 iOS 二进制只能在 macOS 上编译。两条路，选一条。

---

## 路线 A：GitHub Actions（不需要 Mac，推荐）

### 1. 把工程推上去

新建一个仓库（私有公开都行），把解压出来的内容放进去，注意 `.github` 这个目录必须一起上传——里面是构建工作流。

用命令行最稳（Windows 装个 Git 就行）：

```bash
cd 解压后的目录
git init
git add -A
git commit -m "镜配 iOS 版"
git branch -M main
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

> 用网页拖拽上传时，Windows 资源管理器有时会漏掉 `.github` 这类点开头的目录。上传完到仓库首页确认能看到 `.github/workflows/ios-unsigned.yml`。

### 2. 跑工作流

仓库页 → **Actions** → 左边选 **Build unsigned IPA** → 右边 **Run workflow** → 绿色按钮。

流水线会依次做：检查 Xcode 版本 → 装 Flutter 3.50.1 → `pub get` → `analyze` → 跑引擎测试 → `flutter build ios --release --no-codesign` → 打成未签名 IPA → 上传。

大约 6–10 分钟。

### 3. 下载

跑完后进入这次运行，页面底部 **Artifacts** → `LensFit-unsigned-ipa` → 下载得到一个 zip，解压里面是 `LensFit-unsigned.ipa`。

> Artifact 是 zip 包，浏览器下载下来名字是 `LensFit-unsigned-ipa.zip`，**先解压**再喂给爱思助手。

---

## 路线 B：借用一台 Mac

有 Mac 的话更直接：

```bash
brew install flutter cocoapods
cd 工程目录
flutter pub get
flutter build ios --release --no-codesign
# 产物：build/ios/iphoneos/Runner.app
mkdir -p Payload && cp -R build/ios/iphoneos/Runner.app Payload/
zip -qry LensFit-unsigned.ipa Payload
```

同样得到未签名 IPA，接下来走下面的签名步骤。

---

## 签名与安装（爱思助手）

1. 电脑装爱思助手，数据线连 iPhone，手机上点「信任」。
2. 爱思助手 → **工具箱 → IPA 签名**。
3. 添加 `LensFit-unsigned.ipa`，输入你的 Apple ID 和密码（或 App 专用密码），开始签名。
4. 签完在「已签名应用」里点安装，或者回到「应用 → 我的设备」拖进去。
5. 手机上第一次打开若提示「不受信任的开发者」：**设置 → 通用 → VPN 与设备管理 → 开发者 App → 信任**。

**注意有效期**：免费 Apple ID 签名 **7 天**过期，过期后 App 打不开，重签一次即可（数据不会丢）。付费开发者账号（$99/年）是 1 年。

> 用爱思助手签名需要你的 Apple ID 密码，官方客户端会走 Apple 的验证接口。若担心，可以改用 Sideloadly / AltStore（同样免费，7 天）。

---

## 常见报错

| 报错 | 原因与处理 |
|---|---|
| `CocoaPods not installed` | runner 镜像偶尔缺 pod，工作流已内置 `xcodebuild -version` 预检；真遇到就在 Build 步骤前加一行 `sudo gem install cocoapods` |
| `Xcode version too old` / `requires iOS XX SDK` | Flutter 3.50 需要 Xcode 16+。工作流用的是 `macos-15`，正常满足；若 GitHub 换镜像导致 Xcode 变旧，把 `runs-on` 改成 `macos-15` 或 `macos-latest` |
| `No profiles for 'com.lensfit.lensfit' were found` | 出现在加了 `--no-codesign` 之外的手工构建。用工作流的命令，或显式传 `CODE_SIGNING_ALLOWED=NO` |
| `Runner.app not found` | 编译其实失败了，往上翻日志找第一个 `error:`；多半是 Dart 编译错误 |
| 安装时报 `ApplicationVerificationFailed` | 签名没成功或描述文件不匹配：换 Apple ID 重签；确认手机 UDID 已包含（免费签名会自动包含） |
| 装完闪退 | 检查是否是 7 天过期；或重签时用了不同 bundle id 覆盖安装——先卸载旧版本 |
| `Invalid bundle identifier` | 免费 Apple ID 一个账号同时只能有 10 个 App ID，删掉不用的重试 |

---

## 想改成自己的 Bundle ID

改 `ios/Runner.xcodeproj/project.pbxproj` 里的 `PRODUCT_BUNDLE_IDENTIFIER`（共 4 处，其中 3 处是测试 target，只要改不是 `RunnerTests` 的那一处），或者在 Xcode 里改 Runner target 的 Bundle Identifier。免费签名下随便一个唯一字符串即可，例如 `com.你的名字.lensfit`。
