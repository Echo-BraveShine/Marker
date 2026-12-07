# Marker 商店截图素材

更新日期：2026-12-07。青色品牌、柔和背景、整幅应用画面，14 种语言各一套。Windows 宣传标题使用已保留的 **Marker Document**；其他平台保留 **Marker**。

## 目录

- `artwork/<平台>/<语言>/`：带品牌标题与宣传排版的 PNG，每组 4 张。
- `raw/<平台>/<语言>/`：相同场景的完整应用界面画面，每组 4 张。
- `index.html`：可切换设备、语言和版本的离线预览图库。
- `contact-sheet.jpg`：中文素材总览，**不用于商店上传**。
- `manifest.json`：宣传图尺寸与原始画面的对应关系。
- `source-documents/`：截图使用的自编示例 Markdown，不含用户真实文档或隐私数据。

每组按顺序展示：`01-writing` 山景图文与流程图分屏写作、`02-dark` 深色饼图与流程图、`03-preview` 图表/公式/表格排版、`04-export` 导出面板。语言目录为 zh-CN、zh-TW、en-US、ja-JP、ko-KR、de-DE、fr-FR、es-ES、pt-BR、it-IT、ru-RU、tr-TR、pl-PL、id-ID。

## 商店尺寸和选择

| 平台目录 | 输出尺寸 | 推荐用途 |
| --- | --- | --- |
| `windows` | 3840 × 2160 | Microsoft Store Desktop（4K）；最多可传 10 张，本组 4 张 |
| `macos` | 2880 × 1800 | Mac App Store，16:10 |
| `linux` | 2560 × 1440 | Linux 平台展示补充，16:9；非 Flathub 直接提交版 |
| `ios-iphone` | 2622 × 1206 | iPhone 6.1 / 6.3 英寸横屏截图槽位 |
| `ios-ipad` | 2752 × 2064 | iPad 13 英寸横屏截图槽位 |
| `android-phone` | 1920 × 1080 | Google Play 手机横屏，4 张 |
| `android-tablet` | 2560 × 1440 | Google Play 平板横屏，4 张；**优先上传 raw，无额外宣传文案** |

`raw/macos`、`raw/ios-iphone`、`raw/ios-ipad` 与上表尺寸相同；Windows 原始图为 3840×2160，Android 原始图为对应的 16:9 分辨率。

所有 PNG 均为实际 RGB、8 bit/channel、无 alpha，无伪装扩展名。脚本检查尺寸、图片完整性、每组数量及 Google Play 单图 8 MB 上限。所有图片保持完整应用内容，不横向拉伸，不跨截图拼接界面，不添加虚构设备、操作系统标题栏、排行、价格或奖项。

iPhone/iPad 采用本项目实际支持的横屏方向。商店后台若按具体设备组要求不同尺寸，应选择对应槽位；本套未声称支持或提供折叠屏、手表、电视截图。其他安卓厂商商店需要单独核对后台要求。

## 画面来源与提交前核对

**本套是从项目真实 Flutter 控件树按目标平台布局离屏渲染，再做宣传排版；并非 Windows/iPhone/Android 实机截屏。** 未使用 AI 生成界面或伪造功能。离屏引擎的系统字体使用项目随附 OFL 字体作为回退，原生系统栏和摄像头开孔不在画面中。Mermaid 使用项目自带 Mermaid 脚本与生产 WKWebView 渲染器预先生成真实图表快照，再注入同一个预览控件；不伪造图表。图文场景中的山景为原创程序绘制插图，不依赖网络图片请求。

尺寸与编码合规不代表商店审核保证。正式提交前，核对画面与拟发布版本一致；需要严格设备实拍来源时，在真实设备/官方模拟器截取相同场景并替换 `raw` 文件，随后重跑排版脚本。按用户要求，本次未使用本机 Parallels 虚拟机，也未打开或关闭用户正在使用的应用。

官网原始规则（核对日期 2026-11-30）：

- [Microsoft Store 截图](https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/screenshots-and-images)：Desktop 1366×768 起，支持 3840×2160。
- [Apple 截图尺寸](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)：Mac 接受 2880×1800；iPhone 接受 2622×1206 横屏；iPad 13 英寸接受 2752×2064 横屏。
- [Google Play 预览素材](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)：手机 PNG/JPEG 最多 8 MB，支持 16:9 横屏；平板建议至少 4 张，避免界面之外的额外文案。

## 重新生成

在项目根目录，安装 Pillow 到你选择的 Python 虚拟环境。捕捉过程只在 `MARKER_STORE_SCREENSHOTS` 明确设置时执行，普通测试默认跳过：

```sh
python scripts/marketing/prepare_visual_scenes.py # macOS，真实 Mermaid 预渲染
MARKER_STORE_SCREENSHOTS="$PWD/store-listings/_screenshots-source" flutter test test/store_screenshots_test.dart --no-pub
python scripts/marketing/compose_store_screenshots.py
python scripts/marketing/verify_store_screenshots.py
python scripts/marketing/sync_screenshot_assets.py # 同步 Apple deliver / Windows 导入包截图，不更改文案
python scripts/marketing/package_store_assets.py
```

可设置 `MARKER_SCREENSHOT_PROFILE=macos` 等只重拍一类平台，或 `MARKER_SCREENSHOT_LANGUAGE=zh-CN` 只重拍一种语言；`MARKER_SCREENSHOT_SCENE=02-dark` 可只重拍某个场景。需要整体换文案时修改排版脚本 `COPY`；应用画面来自真实主界面和真实导出面板，不修改图片中的按钮或功能。

Linux 补充素材不声称通过 Flathub 截图要求。Flathub 要求在 Linux 上原生截取应用窗口并包含其原生装饰，不接受额外宣传排版；应在正式 Linux 环境重新截取。[Flathub 规则](https://docs.flathub.org/docs/for-app-authors/metainfo-guidelines/quality-guidelines)。

## 多语言与 Windows 批量导入

全部 14 种语言 × 7 类设备 × 4 个场景，共 392 张宣传版、392 张应用原图。Windows 多语言素材及导入步骤见 `../windows/批量导入说明.md`。
