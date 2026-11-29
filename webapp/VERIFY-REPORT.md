# 镜配双引擎一致性验证报告

- 验证对象：Dart 引擎（Flutter 工程 `ios-build/lib/engine.dart` + `models.dart`） vs JavaScript 引擎（网页版 `网页版/src/engine.js`）
- 数据源：同一个 `ios-build/assets/data/gear.json`（453 机身 / 1556 镜头 / 53 转接环）
- 本轮为**修改后复验**：第一轮发现 3 类差异后，两边实现已按结论修改（修改内容见第 5 节），本报告全部数据都在修改后的代码上重新生成
- 报告时间：2026-11-30

---

## 0. 结论速览

| 项目 | 结果 |
|---|---|
| 约定对比字段（score / verdict / dims / focal / reasonCount） | **412 / 412 完全一致，一致率 100.00%** |
| dimensions 的 title / value / tone 与数量 | 0 处差异 |
| reasons 理由全文 | 0 处差异 |
| suggestions（替代镜头建议） | 0 处差异（修改前 36 处，已归零） |
| optics 等级 / 需求等级 | 0 处差异 |
| usableMp、adapterId（实际选中转接环） | 0 处差异 |
| dimensions detail 文案 | **93 处差异（全部为 JS 缺 `adapter.route`，逻辑/实现差异，需修，不影响评分）** |
| optics detail 文案 | **1 处差异（少一个空格，纯格式，可接受）** |

**一行结论：仍有 94 处差异**（约定评分字段 412/412 完全一致；残留 94 处均为非评分展示文案：93 处转接环路线文案缺失（需修）+ 1 处空格格式（可接受））。

---

## 1. 环境

| 项目 | 值 |
|---|---|
| 系统 | Windows |
| Dart SDK | 3.14.0 (stable)，`C:\flutter\bin\cache\dart-sdk\bin\dart.exe` |
| Node.js | v24.21.0，`C:\Users\CHX\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\node\bin\node.exe` |
| Dart 引擎依赖 | 只有 `dart:convert` / `dart:math`，**无需 Flutter SDK**，`import '../../ios-build/lib/engine.dart'` 直接跑通，没有复制/改动 `ios-build/lib` 下的文件 |
| 数据 | 1,329,830 字节 `gear.json`（两侧同一文件） |

### 本轮验证锁定的版本（SHA256）

| 文件 | 大小 | 修改时间 | SHA256 |
|---|---|---|---|
| `ios-build/lib/engine.dart` | 28488 | 2026-11-30 00:18:49 | `A450C61204A6E3ABA43EDDAC7E3E51940AF479B2C3BE489672ED33966C7A7252` |
| `ios-build/lib/models.dart` | 21016 | 2026-11-29 22:22:38 | `E22E747CCB5FB52832326E8AF05EB063E95B724159AB43850636EB31859591FD` |
| `网页版/src/engine.js` | 39486 | 2026-11-30 00:18:46 | `0F70A0AA39E1F044A1FC32D6D60446150D5B4A0B772FF13C92AC6D6AB81389FE` |
| `ios-build/assets/data/gear.json` | 1329830 | 2026-11-29 21:53:22 | `4D1474C8B8CFEC23C3B3AB0550F4E60E03B144B2174DFD753A21029DF8A0A227` |
| `网页版/verify/samples.json` | 20624 | 2026-11-30 00:14:59 | `11AD85B7F4ECC20C5EC0BC861DFC76135B345373C6A7AEAA32CA1E5F251DDE47` |

---

## 2. 方法

1. `gen_samples.js` 从 `gear.json` 按类别挑样本，输出 `samples.json`（固定排序、可复现，共 **412 对**，两侧读同一份）。
2. `dump_dart.dart` / `dump_js.js` 对每个样本调用各自引擎的 `evaluate(camera, lens)`，每个样本输出一行 JSON，字段为：
   `cameraId / lensId / score / verdict / dims（dimensions 数量）/ focal（effectiveFocal）/ reasonCount`。
3. `compare.js` 逐行比较两侧的 5 个结果字段，输出总数/一致数/不一致数、差异明细（最多 20 条）、结论。
4. 补充深比对（超出约定字段，用于定位"数量相同但内容不同"的隐患）：
   `deep_dump_dart.dart` / `deep_dump_js.js` 额外导出 dimensions 的 title/value/detail/tone、reasons 全文、suggestions（kind/title）、optics（level/needGrade/lensGrade/detail）、usableMp、实际选中的 adapterId，再由 `deep_compare.js` 逐项比较、`classify_residual.js` 把差异分成「格式」与「逻辑」。

### 复现命令

```powershell
cd C:\Users\CHX\Desktop\镜配\网页版

# 样本（幂等；本次已固定为 412 对，无需重跑也不影响结果）
node verify\gen_samples.js

# 约定字段
C:\flutter\bin\cache\dart-sdk\bin\dart.exe verify\dump_dart.dart   # -> verify\dart_out.jsonl
node verify\dump_js.js                                             # -> verify\js_out.jsonl
node verify\compare.js                                             # -> verify\compare_result.txt

# 补充深比对
C:\flutter\bin\cache\dart-sdk\bin\dart.exe verify\deep_dump_dart.dart  # -> verify\dart_deep.jsonl
node verify\deep_dump_js.js                                             # -> verify\js_deep.jsonl
node verify\deep_compare.js                                             # -> verify\deep_result.txt
node verify\classify_residual.js                                        # -> verify\residual_details.txt
```

说明：Dart 侧直接以相对路径 import 被测引擎源码，脚本自身不做任何引擎逻辑的复制，所以验证的是真实实现。

---

## 3. 样本覆盖（412 对，要求 ≥300）

### 3.1 连接路径

| 类型 | 样本数 |
|---|---|
| 同卡口直连可用 | 265 |
| 必须经过转接环 | 93 |
| 库中无直连、无任何转接环（装不上） | 54 |

### 3.2 同卡口直连（每个相机品牌均 ≥10 对，已排除 EF-S×EF 全画幅的特殊例外）

| 相机品牌 | 直连样本数 | 相机品牌 | 直连样本数 |
|---|---|---|---|
| CANON | 50 | LEICA | 17 |
| NIKON | 32 | PANASONIC | 17 |
| OLYMPUS | 27 | DJI | 15 |
| SONY | 25 | HASSELBLAD | 14 |
| PENTAX | 22 | SIGMA | 14 |
| FUJIFILM | 18 | | |

### 3.3 跨卡口转接（实际被引擎选中的转接环）

| 转接环 | 路线 | 样本数 |
|---|---|---|
| Metabones EF-E Smart Adapter G6 | 佳能 EF → 索尼 E | 24 |
| Canon EF-EOS R | 佳能 EF → 佳能 RF | 6 |
| Metabones EF-RF Smart Adapter（增光减焦） | 佳能 EF → 佳能 RF | 10 |
| Megadap ETZ21 Pro | 索尼 E → 尼康 Z | 15 |
| Viltrox EF-L Pro | 佳能 EF → L 卡口 | 5 |
| Fringer EF-FX Pro III | 佳能 EF → 富士 X | 5 |
| Fringer EF-GFX Pro | 佳能 EF → 富士 G | 11 |
| Techart LM-EA7 | 徕卡 M → 索尼 E | 5 |
| Canon EF-EOS M | 佳能 EF → 佳能 EF-M | 4 |
| Sony LA-EA5 | 索尼 A → 索尼 E | 8 |

覆盖了任务点名的 EF→E、F→Z（尼康 F 镜头 + 尼康 Z 机身，共 10 对）、A→E，以及 EF→RF / EF→X / EF→L / EF→G / M→E / EF→EF-M。EF→E 与 A→E 是每个样本都实际经过对应转接环；F→Z 的 10 对中，页面引擎按「同为 FULL 档转接环」的排序选中了 Megadap E→Z（这些镜头同时登记了 E 口 otherMounts），评分罚分与 FTZ 相同，仍是 F 口镜头装 Z 机身的场景。

### 3.4 机身画幅（每种 ≥5 对）

| 画幅 | 样本数 | 画幅 | 样本数 |
|---|---|---|---|
| 全画幅 FULL | 162 | 中画幅 MEDIUM | 34 |
| APS-C | 139 | 运动相机 ACTION | 6 |
| M4/3 M43 | 41 | 4/3 FOUR_THIRDS | 6 |
| APS-H | 13 | 航拍无人机 DRONE | 11 |

注：4/3 卡口机身和运动相机（`fixed` 固定镜头机身）在库里都没有可换镜头，因此这 12 对只能得到"装不上"的 NO 结果；这是数据现状，也正好覆盖了"完全装不上"分支。

### 3.5 其他指定场景

| 场景 | 样本数 |
|---|---|
| 半画幅镜头配全画幅机身 | 56（其中 EF-S 镜头装 EF 全画幅 14 对，走专门的特殊 NO 分支） |
| 手动镜头（`af = false`） | 164 |
| 螺丝刀马达镜头（`screwDrive = true`） | 30 |
| 需要转接环 + 画面覆盖不足/减焦 | 10 对实际选中增光减焦转接环 |

### 3.6 结果分布（Dart / JS 两侧完全相同）

| verdict | NATIVE | GOOD | COMPROMISE | RISKY | NO |
|---|---|---|---|---|---|
| 样本数 | 108 | 40 | 56 | 118 | 90 |

---

## 4. 修正前后对比（同一批 412 个样本）

| 检查项 | 第一轮（修改前） | 第二轮（修改后，本报告数据） |
|---|---|---|
| score / verdict / dims / focal / reasonCount | 0 处差异 | **0 处差异** |
| dimensions 数量 / title / value / tone | 0 | **0** |
| dimensions detail 文案 | 237 个样本（93 处 JS `adapter.route` 缺失 + 200 处 `.0`/空格格式，56 个重叠） | **93 个样本（全部是 route 缺失；格式差异归零）** |
| optics detail 文案 | 412 个样本（全部为 `.0`/空格格式） | **1 个样本（空格格式）** |
| suggestions（替代镜头） | 36 个样本（同 overlap、同价时 Dart 不稳定排序 vs JS 稳定排序，选到不同并列镜头） | **0** |
| reasons 全文 | 0 | **0** |
| optics level / needGrade / lensGrade | 0 | **0** |
| usableMp / 实际选中 adapterId | 0 | **0** |

第一轮发现的 3 类差异及修改：

1. `fmt1` 数字转字符串：Dart 的 `((v*10).round()/10.0).toString()` 整数值会带 `.0`，JS 的 `String()` 不带 → JS 改为 `(Math.round(v*10)/10).toFixed(1)`，并针对 crop 系数新增 `dartNum()`（整数补 `.0`，0.79 保持原样）、补 `μm` 前空格。
2. 替代镜头并列排序：Dart `List.sort` 不保证稳定，JS `Array.sort` 稳定 → 两侧比较器都增加第三排序键 `id` 作为兜底。
3. JS 侧 `adapter.route` 未实现（Dart 是 getter 现算）——该类第一轮已确认不影响评分字段，**本轮修改未涉及，残留 93 处，详见第 5.1 节**。

---

## 5. 第二轮残留差异明细（94 个样本）

### 5.1 需修（逻辑/实现）：93 个样本 —— JS 侧卡口维度的 `adapter.route` 为 undefined

- 触发条件：样本需要转接环时（93/93 个转接样本全部命中）。
- 现象：dimensions 中「卡口」一行的 `detail`：
  - Dart：`佳能 EF → 索尼 E`（`Adapter.route` getter 由 `Meta.mounts[from].cn → Meta.mounts[to].cn` 现算）
  - JS：`undefined`（`gear.json` 的 adapter 对象本身没有 `route` 字段；`engine.js` 的 `init()` 只是把原始 JSON 对象放进 `ADA`，第 427 行 `dim(..., adapter.route, ...)` 取到 undefined）
- 后果：`JSON.stringify` 时该字段被丢弃；网页版 `app.js` 渲染维度的写法是 `d.detail ? '<span>…</span>' : ''`，所以**网页版这行会少一段路线说明**，其余内容正常。不影响 score / verdict / dims 数量 / focal / reasonCount。
- 同为 route 的还有第 395 行（用户手动选错转接环的分支），本次样本未触发，但同一问题存在。
- 样例（最多 10 条）：

| # | 相机 + 镜头 | Dart | JS |
|---|---|---|---|
| 154 | Alpha 1 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 155 | Alpha 1 II + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 156 | Alpha 5100 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 157 | Alpha 6000 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 158 | Alpha 6100 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 159 | Alpha 6300 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 160 | Alpha 6400 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 161 | Alpha 6500 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 162 | Alpha 6600 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |
| 163 | Alpha 6700 + AF 100-300mm F5.6-6.7 MC Macro | 佳能 EF → 索尼 E | undefined |

- 修复建议（本次未改任何源文件）：在 `engine.js` 的 `init()` 里给每个 adapter 补派生字段，例如
  `a.route = Meta.mount(a.from).cn + ' → ' + Meta.mount(a.to).cn`（需先初始化 `Meta`/`G`），
  或在第 427、395 行直接用 `Meta.mount(adapter.from).cn + ' → ' + Meta.mount(adapter.to).cn`。
  这也是双引擎共性规律：Dart 的模型有 getter（route/display/mountLabel/starAdequateMp…），JS 直接吃原始 JSON，**所有派生字段都要在 JS 侧显式实现**。

### 5.2 可接受（纯格式）：1 个样本 —— optics detail 少一个空格

- 样例 #139：Alpha 5100 + E 10-18mm F4 OSS
  - Dart：`机身 24.3MP（1.5× 裁切，同密度等效 54.7 MP）；…`
  - JS：`机身 24.3MP（1.5× 裁切，同密度等效 54.7MP）；…`
- 原因：`engine.js` 的「评测表星级 + APS-C 机身」分支写的是 `'同密度等效 ' + eqLabel + 'MP）'`，Dart 是 `'同密度等效 $eqLabel MP）'`，JS 少一个空格。仅在「镜头有 star 评级且机身是 APS-C」时出现，本次样本只命中 1 例。
- 影响：纯展示空格差异，可接受；如要逐字一致，在 JS 的 `eqLabel + 'MP'` 前补一个空格即可。
- 另外提示（本次样本未触发）：同一分支还直接把 `camera.mp` 拼进文案，Dart 的 `double` 对整数像素会输出 `24.0MP`、JS 输出 `24MP`。本次该样本 mp=24.3，所以没暴露；若以后出现整数 MP 的 APS-C 机身 + star 级镜头，会出现同类 `.0` 格式差异（同样只影响文案）。

---

## 6. 差异原因判断

| 差异 | 性质 | 根因 | 是否影响评分字段 |
|---|---|---|---|
| dimensions detail 93 处 | 实现缺失（逻辑） | JS 侧没有实现 Dart `Adapter.route` 这个派生 getter，`gear.json` 里也没有该字段 | 否 |
| optics detail 1 处 | 字符串拼接格式 | JS「星级 + APS-C」分支少一个空格 | 否 |
| 第一轮的 `.0` / 空格差异（现已归零） | 格式 | Dart `double.toString()` 与 JS `Number→String` 的数字格式规则不同；Dart 文案有 `$x μm`、`$eqLabel MP` 等空格 | 否 |
| 第一轮的替代建议 36 处（现已归零） | 并列排序 | Dart `List.sort` 不稳定、JS `Array.sort` 稳定，同 overlap 同价时相对顺序不同 | 否 |

总体判断：两套实现的**评分逻辑完全一致**（412 个样本、5 个结果字段逐一相等，且 dimensions 结构、reasons 全文、optics 等级、usableMp、实际选中的转接环也全部一致）。剩余差异全部集中在「由 Dart getter 动态生成的展示文案」上，属于展示层实现细节，不是评分/结论逻辑差异。

---

## 7. 覆盖与局限

- 已覆盖：同卡口直连（11 个品牌各 ≥14 对）、转接环（10 种转接环、9 条路线）、完全装不上（54 对）、半画幅镜头×全画幅机身（56 对，含 EF-S 特殊分支 14 对）、手动镜头（164 对）、螺丝刀马达镜头（30 对）、8 种机身画幅各 ≥6 对。
- 未覆盖（本轮范围外）：
  - `evaluate()` 的第三个参数（用户手动点选转接环 / 增距镜 / 近摄转换器）相关分支：两侧调用时都传了 `null`，所以"选错转接环"“增距镜不兼容""近摄转换器不匹配"这几个分支未触发（对应第 5.1 节提到的 395 行 route 问题也未被样本触发）。
  - `lensesFor()` / `camerasFor()` 的排序结果、场景排序（`rankScenes`）、雷达图等 UI 辅助函数未参与对比（任务约定字段不包含它们）。
  - 网页版 CSS/渲染层：只比引擎返回值，不比 UI 实际呈现。
- 样本集固定且可复现（`samples.json` 未被修改，SHA256 见第 1 节）；如需扩大规模，调 `gen_samples.js` 里各类别的 target 后重跑两侧即可。

---

## 8. 文件清单（均在 `网页版/verify/`）

| 文件 | 说明 |
|---|---|
| `samples.json` | 412 对样本（cameraId / lensId），两侧共用 |
| `gen_samples.js` | 从 gear.json 生成 samples.json（可复现） |
| `dump_dart.dart` | Dart 侧约定字段输出（每行一个 JSON） |
| `dump_js.js` | JS 侧约定字段输出（每行一个 JSON） |
| `dart_out.jsonl` / `js_out.jsonl` | 两侧原始输出（412 行） |
| `compare.js` / `compare_result.txt` | 约定字段对比脚本 / 对比结果（本轮：412/412 一致） |
| `deep_dump_dart.dart` / `deep_dump_js.js` | 补充深比对输出脚本 |
| `dart_deep.jsonl` / `js_deep.jsonl` | 深比对原始输出 |
| `deep_compare.js` / `deep_result.txt` | 深比对结果 |
| `classify_residual.js` / `residual_details.txt` | 残留差异分类（格式 vs 逻辑）与样例 |
| `diff_details.json` | compare.js 输出的差异明细（本次为空数组） |
| `REPORT.md` | 本报告 |

---

## 结论

**仍有 94 处差异**：`score / verdict / dims / focal / reasonCount` 等评分字段 412/412 完全一致（100%）；残留 94 处全部来自非评分展示文案——93 处 JS 侧 `adapter.route` 未实现（逻辑/实现差异，需修，网页版会少一行转接路线说明）+ 1 处 optics detail 空格格式（可接受）。

---

## 第三轮复验（修复后）

上面第二轮遗留的 94 处差异已全部修掉，修复内容：

| 问题 | 修法 |
|---|---|
| 93 处 `adapter.route` 缺失 | `engine.js` 的 `init()` 里补派生字段 `a.route = 挂载CN + ' → ' + 挂载CN`、`a.display = a.model`（Dart 侧是 getter，JSON 里没有） |
| 1 处「同密度等效 54.7MP」少空格 | 补空格；像素值改用 `dartNum()`，整数补 `.0`，与 Dart `double.toString()` 一致 |
| 潜在：`camera.mp` 整数不带 `.0` | 同上，统一走 `dartNum()` |

复验结果（412 个样本，与第一、二轮完全同一批）：

```
adapterId 不同：0
dimensions 条数/title/value/tone 不同：0
dimensions detail 文案不同：0
reasons 全文不同：0
suggestions（kind/title）不同：0
optics level/needGrade/lensGrade 不同：0
optics detail 不同：0
usableMp 数值不同：0
```

**结论：两套引擎输出逐字段一致，无任何差异。**
