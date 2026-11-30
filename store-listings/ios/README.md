# Marker · iOS / iPadOS App Store 提交素材

商店名称：Marker Document；Bundle ID：com.ekko.marker；文案按首版 1.0.0 编写。

- `metadata/<语言>/`：14 语言的名称、副标题、推广文本、描述、关键词、版本说明和 JSON。
- `metadata-review.csv`：审阅和复制用，不是 Apple 后台的 CSV 导入模板。
- `screenshots/artwork/`：带宣传排版，每设备每语言 4 张。
- `screenshots/raw/`：纯应用画面，可选作商店截图或审核附件。
- `review-notes-en.txt`、`review-notes-zh.txt`：审核操作说明草稿。
- `submission-checklist.md`：隐私政策网址、支持网址、联系人等待确认事项。
- `manifest.json`：字段长度和素材数量记录。

语言：zh-Hans、zh-Hant、en-US、ja、ko、de-DE、fr-FR、es-ES、pt-BR、it、ru、tr、pl、id。

截图尺寸：iPhone 2622×1206（6.1 / 6.3 英寸横屏）；iPad 2752×2064（13 英寸横屏）。每组展示分屏写作、深色主题、排版预览、导出面板。选择 artwork 或 raw 中一套上传，不要重复场景。

截图复用真实 Flutter 界面的离屏平台布局渲染，**不是实机截屏**。没有运行模拟器或虚拟机。提交前请确认与此次二进制的实际体验一致。本地检查不代表 Apple 审核已通过。

已检查：名称和副标题 ≤30 字符，推广文本 ≤170 字符，描述 ≤4000 字符，关键词 ≤100 UTF-8 字节。翻译为助手草稿，建议母语审校。首次发布若后台不要求版本更新说明，可不填 `release_notes.txt`。

官方要求：https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information
截图要求：https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
