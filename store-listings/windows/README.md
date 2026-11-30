# Marker Document · 应用商店多语言介绍

本目录保存 **Microsoft Store（Windows）** 的中文介绍及其他 13 种语言版本，共 14 种语言。沿用已经确认的中文版，功能范围与当前应用一致；文案不包含捐赠、应用内检查更新、价格、排行或未经证实的承诺。

## 批量导入

完整步骤见 [批量导入说明](批量导入说明.md)。图片素材位于 `Marker-Store-Import/images/`；已根据你提供的 Partner Center 官方模板生成最终 `Marker-Store-Import/listings.csv`，可以选择整个文件夹导入。

## 如何使用

打开 `microsoft-store/<语言>/`，直接复制对应纯文本文件：

- `description.txt`：完整产品介绍、8 项功能、界面支持语言和 Windows 系统要求。
- `short-description.txt`：简短介绍，控制在 80 个 Unicode 字符以内，方便用于商店摘要等位置；具体字段限制仍以商店后台为准。

所有文件为 UTF-8，不带 Markdown 标记，避免复制时把排版符号带入商店。产品名称固定为 **Marker Document**。

| 语言 | 文件夹 |
| --- | --- |
| 简体中文 | [zh-CN](microsoft-store/zh-CN/description.txt) |
| 繁體中文（台灣） | [zh-TW](microsoft-store/zh-TW/description.txt) |
| English (US) | [en-US](microsoft-store/en-US/description.txt) |
| 日本語 | [ja-JP](microsoft-store/ja-JP/description.txt) |
| 한국어 | [ko-KR](microsoft-store/ko-KR/description.txt) |
| Deutsch | [de-DE](microsoft-store/de-DE/description.txt) |
| Français | [fr-FR](microsoft-store/fr-FR/description.txt) |
| Español | [es-ES](microsoft-store/es-ES/description.txt) |
| Português (Brasil) | [pt-BR](microsoft-store/pt-BR/description.txt) |
| Italiano | [it-IT](microsoft-store/it-IT/description.txt) |
| Русский | [ru-RU](microsoft-store/ru-RU/description.txt) |
| Türkçe | [tr-TR](microsoft-store/tr-TR/description.txt) |
| Polski | [pl-PL](microsoft-store/pl-PL/description.txt) |
| Bahasa Indonesia | [id-ID](microsoft-store/id-ID/description.txt) |

这里使用商店地区标签；应用内的 `zh-Hans` 对应此处 `zh-CN`，`zh-Hant` 对应 `zh-TW`。其他界面语言对应其常用商店地区版本，不表示增加了不同地区的独立功能。

## 范围与维护

这套文案包含 Windows 10 2004（19041）及以上 x64、Windows 11、Microsoft Edge WebView2 Runtime 等要求，**不能原样用于 macOS/iOS/Android 商店**。为其他平台发布时，应先替换系统要求，核对各平台真实功能与导出方式。

这些翻译为多语言文案初稿，已检查条目完整性、产品名称、格式名称、版本数字和简短介绍长度；这不等同所有语言均经过母语编辑审校。正式上线前建议结合当地表达习惯作最终校对。

后续有功能变更时，以 `microsoft-store/zh-CN/description.txt` 为基准同步各语言；`manifest.json` 记录本批语言与文案长度，生成日期为 2026-11-30。商店素材不替代应用内国际化资源，也不会更改程序名称、应用功能或设置。

本地校验并刷新文案索引：`python3 scripts/marketing/validate_store_listings.py`。
