# 安装到 iPhone

## 前提

- iPhone 系统 **iOS 15 或更高**
- Windows 电脑装 **爱思助手**
- 一个 **Apple ID**（免费账号即可，签出来 7 天有效）

## 步骤

1. 数据线连 iPhone，手机上点「信任此电脑」。
2. 爱思助手 → **工具箱 → IPA 签名**。
3. 点「添加 IPA 文件」，选 `LensFit-unsigned.ipa`。
4. 输入 Apple ID 和密码（开了两步验证的账号，建议用 App 专用密码：appleid.apple.com → 登录与安全 → App 专用密码）。
5. 点「开始签名」，等 1–3 分钟。
6. 签名完成后，在「已签名应用」里右键 → 安装到设备；或直接把签名后的 IPA 拖进「应用 → 我的设备」。
7. 手机上找到「镜配」图标，首次打开会提示「不受信任的开发者」：
   **设置 → 通用 → VPN 与设备管理 → 开发者 App → 选你的 Apple ID → 信任**。

## iOS 16 及以上：必须开「开发者模式」

免费证书签出来的 App 属于开发签名，iOS 16 起需要在手机上打开开发者模式，否则点了图标只会闪一下打不开：

**设置 → 隐私与安全性 → 拉到最底 → 开发者模式 → 打开 → 重启手机 → 重启后确认「打开」**

（如果找不到这个选项，先完成一次第 6 步的安装，选项才会出现。）

## 怎么确认装对了

- 图标是深色底金色镜头标，名字「镜配」
- 打开后首页显示：453 台机身 · 1556 支镜头 · 19 种卡口
- 随便点一个卡口进去，能看到具体机型列表
- 选一台机身 →「看这台机身能装哪些镜头」，列表第一屏应该有分数

## 常见失败

| 现象 | 原因 | 处理 |
|---|---|---|
| 装到最后提示「无法安装」/ 进度条卡 99% | 签名失败或描述文件不匹配 | 换 Apple ID 重签；确认手机已连接且已信任 |
| 图标在但点了闪退 | 未开开发者模式（iOS 16+） | 见上面「必须开开发者模式」 |
| 提示「不受信任的开发者」 | 描述文件未信任 | 设置 → 通用 → VPN 与设备管理 → 信任 |
| 用了 7 天后打不开 | 免费证书过期 | 重新签名安装一次，App 内数据不丢 |
| 签名时报 `requires a provisioning profile` | 爱思助手没拿到有效描述文件 | 退出账号重新登录；或换 Sideloadly |
| 提示 App 数量超限 | 免费 Apple ID 最多同时 10 个 App ID | 到 appleid.apple.com 或 Xcode 里删掉不用的 |
| 装完是英文名 Lensfit | 用了旧的包 | 重新下载 artifact，新版显示名是「镜配」 |

## 更新到新版本

App 本身不联网、不自动更新。有新版本时：

1. 重新下载 `LensFit-unsigned.ipa`
2. 用同一个 Apple ID 签名
3. 直接覆盖安装（**不要先卸载**，否则「我的器材」「收藏」会清空）

## 数据存放在哪

「我的机身 / 我的镜头 / 收藏」存在 App 沙盒的 `NSUserDefaults` 里，卸载 App 会一起删掉；覆盖安装则保留。

---

## 签名前先体检这个 IPA

```bash
python3 tool/verify_ipa.py LensFit-unsigned.ipa --gear assets/data/gear.json
```

会检查：Payload 结构、Info.plist、Bundle ID、版本、最低系统、可执行文件是不是 arm64、
`gear.json` 是否真的打包进去（并和源文件逐字节比对）、Flutter.framework 是否齐全、
以及签名状态。全绿再拿去签，省得签完装到手机才发现包里没数据。

当前这个包的结果：14 项检查，0 错误，1 警告（见下）。

### 关于那条警告：嵌套 framework 带 ad-hoc 签名

Flutter 的 `App.framework` / `Flutter.framework` / `objective_c.framework` 里带有 Xcode 生成的
ad-hoc 签名（`_CodeSignature/CodeResources`）。这是正常的，但**签名工具必须把嵌套 framework 一起重签**，
否则装上去可能一打开就闪退（`invalid signature`）。

- 爱思助手：正常情况会自动重签所有嵌套 bundle。
- 如果它报签名失败或装完闪退：换 **Sideloadly** 或 **AltStore**（两者都会递归重签），
  这两个工具同样支持免费 Apple ID，7 天有效。
- 极端情况下需要先去掉旧签名再签，这一步要 macOS 的 `codesign --remove-signature`，
  Windows 上做不了——换工具更省事。
