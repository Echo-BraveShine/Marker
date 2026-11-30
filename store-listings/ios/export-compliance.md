# 出口合规声明说明

工程 Info.plist 已设置 ITSAppUsesNonExemptEncryption = false，表示不使用需要提交非豁免加密证明的加密功能，并非声称没有任何加密相关代码。

核对当前项目：crypto 包用于 SHA-256 文件摘要、资源去重和内容校验；未发现自定义文档加密、加密通信协议或带密码的 ZIP 导出。网络图片请求包含 HTTPS/TLS，因此后台问卷不应笼统声称“完全不使用任何加密”。应按实际加密用途和后台问题选择适用的豁免项。

已上传的旧构建不会被源码改动更新。可在 App Store Connect 该构建的“缺少出口合规证明 → 管理”中完成问卷；后续重新构建并上传才会包含新声明。若后台问到自研/非标准加密算法，本项目当前未发现；若问到包含或使用加密，应考虑 HTTPS 与第三方运行时，不能只看是否自己写了算法。

不需要编造 ITSEncryptionExportComplianceCode 或上传不存在的证明。若后续增加密码保护、文档加密、VPN 或其他加密库，需重新核对声明。

官方说明：https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption
官方出口合规概览：https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/
