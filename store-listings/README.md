# Marker · 商店提交素材

所有商店文案、截图、审核说明和交付压缩包集中在这里，按平台区分：

| 平台 | 文件夹 | 压缩包 |
| --- | --- | --- |
| iOS / iPadOS | [ios](ios/README.md) | [Marker-ios-AppStore.zip](ios/Marker-ios-AppStore.zip) |
| macOS | [macos](macos/README.md) | [Marker-macos-AppStore.zip](macos/Marker-macos-AppStore.zip) |
| Windows | [windows](windows/README.md) | [Marker-Store-Import.zip](windows/Marker-Store-Import.zip) |

每个平台包含 14 种语言素材。Apple 和 Windows 商店名称统一为用户确认的 Marker Document。

Windows 压缩包解压后，后台选择「导入文件夹 → Marker-Store-Import」。Apple 包的 CSV 为文案审阅表，不可直接按 Microsoft Store 的方式导入。

[_screenshots-source/index.html](_screenshots-source/index.html) 是所有设备及语言的源图预览库，含其他平台备用截图；正式提交请使用对应平台文件夹里的素材。源图为真实 Flutter 离屏布局渲染，并非实机截图。翻译为助手草稿，建议发布前审校。

本目录没有上传或提交任何商店审核。

## Apple 多语言批量上传

已配置 Fastlane deliver，步骤见 [Fastlane 使用说明](Fastlane使用说明.md)。本地预览：[iOS](ios/deliver/review.html)、[macOS](macos/deliver/review.html)。上传仅更新文案和截图，不提交审核。
