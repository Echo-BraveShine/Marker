# Fastlane 多语言素材上传

已经配置 iOS / macOS 各 14 种语言。现有 Apple 应用记录必须使用 Bundle ID `com.ekko.marker`，并已添加对应平台及待提交版本。版本号自动读取根目录 `pubspec.yaml`（不含 + 构建号）。

## 安装及本地预览

在项目根目录执行：

```sh
bundle config set --local path vendor/bundle
bundle install
bundle exec fastlane prepare
bundle exec ruby fastlane/verify_assets.rb
```

不登录 Apple，也可直接运行：

```sh
python3 scripts/marketing/prepare_deliver.py
```

打开 `ios/deliver/review.html`、`macos/deliver/review.html` 审阅全部语言的文案与图片。`deliver/` 是可重新生成的目录，修改源文案应编辑对应平台 `metadata/<语言>/` 下的 txt，修改截图应编辑 `screenshots/artwork/`。原图不会上传。生成器会移除旧生成文件，防止旧尺寸混入。

iOS 按语言合并 iPhone 2622×1206 和 iPad 2752×2064 两组；Mac 为 2880×1800。文件名前缀避免不同设备同名覆盖，Fastlane 根据分辨率识别设备组。首版默认不上传 release_notes，后续版本可传 `include_release_notes:true`。

## 配置账号凭据（推荐 API Key）

在 App Store Connect「用户和访问 → 集成 → App Store Connect API」创建有权编辑该应用的团队 API Key，通常使用 App Manager 权限；下载 `.p8`，记录 Key ID 和 Issuer ID。若没有创建权限，请由 Account Holder / Admin 配置。Apple Developer Team ID 不是 Issuer ID。

将凭据 JSON 存放在仓库外，或忽略目录 `fastlane/keys/` 下。Fastlane JSON 格式如下，其中 key 是 .p8 文件的完整文本，不是文件路径；JSON 字符串中的换行需写为 `\n`。

```json
{
  "key_id": "你的 Key ID",
  "issuer_id": "你的 Issuer ID",
  "key": "-----BEGIN PRIVATE KEY-----\n私钥内容\n-----END PRIVATE KEY-----",
  "in_house": false
}
```

不要将真实密钥粘贴到聊天或提交 Git。把文件权限设为仅当前用户可读：

```sh
chmod 600 /完整路径/app-store-connect.json
export APP_STORE_CONNECT_API_KEY_PATH=/完整路径/app-store-connect.json
```

以上适用于团队 API Key；不要把个人 API Key 的配置与团队 Issuer ID 混用。

## 上传（会写入 App Store Connect）

确认预览后，在项目根目录分别运行：

```sh
bundle exec fastlane upload_ios_metadata
bundle exec fastlane upload_macos_metadata
```

Fastlane 会显示 HTML 预览确认，再更新当前待提交版本。脚本不创建新应用、不上传 IPA/PKG、不提交审核、不自动发布、不改价格或隐私申报，也不会创建待提交版本。必须在后台先添加好平台和对应版本。

**截图默认追加，不清空已有截图。** 若此前已传了旧尺寸或重复图，确认要用本地全部截图替换后台截图时，再使用：

```sh
bundle exec fastlane upload_ios_metadata replace_screenshots:true
# Mac 同理：upload_macos_metadata replace_screenshots:true
```

该选项会让 deliver 清除所处理设备组的原截图并上传本地组，执行前请留存后台旧素材。不上传 App 预览视频。

## 支持网址及隐私政策

已有后台内容可保留；如需本次填写，在运行命令前设置真实公开网址：

```sh
export MARKER_SUPPORT_URL=https://你的真实支持页面
export MARKER_PRIVACY_URL=https://你的真实隐私政策页面
```

会复制到每个语言目录；如各语言使用不同网址，应扩展生成器的映射，而不是修改临时生成目录。未设置变量时，不生成这些字段文件，不提供空白占位网址。

## 尚未完成的账号事项

本地配置和离线验证不代表已连接你的 App Store Connect。实际上传需有效凭据、可编辑的应用版本及对应权限。审核联系人、隐私政策、App 隐私、年龄分级、出口合规等仍按后台要求确认。

官方文档：https://docs.fastlane.tools/actions/deliver/
API Key：https://docs.fastlane.tools/app-store-connect-api/

本机已用 Gemfile.lock 锁定的 Fastlane 2.242.0 完成 prepare 和全部 168 张截图的设备组识别验证。后续安装请使用 bundle install 保持一致版本。

## 使用默认凭据的一键 iOS 上传

凭据放在 `fastlane/keys/app-store-connect.json` 后，从项目根目录执行：

```sh
./scripts/marketing/upload-ios-metadata.sh
```

脚本会定位项目目录、使用默认凭据，并在缺少依赖时安装锁定版本的 Fastlane。会实际上传文案和截图，保留 Fastlane 的预览确认，不提交审核。也支持传入已有 lane 参数，例如 `replace_screenshots:true`；该参数会替换后台截图，使用前请确认。

## 使用默认凭据的一键 macOS 上传

共用 `fastlane/keys/app-store-connect.json`，在项目根目录执行：

```sh
./scripts/marketing/upload-macos-metadata.sh
```

仅上传 macOS 多语言文案和截图，保留上传前预览确认，不上传安装包或提交审核。可传 `replace_screenshots:true` 替换对应后台截图；默认不清空。

一键 iOS 和 macOS 上传脚本已默认设置：

- 隐私政策：https://weibo.com/3564151515/4562240130518656
- 支持页面：https://weibo.com/3564151515

以上网址会写入全部 14 种语言的对应字段。

## 商店名称

已根据确认，将 iOS 和 macOS 全部 14 种语言的商店名称设为 `Marker Document`，会通过 name.txt 上传。名称源记录为 `store-listings/apple-store-name.txt`；应用内名称和 Bundle ID 不变。Apple 仍会逐语言检查名称可用性。

## 已处理的 Fastlane 首版兼容问题

- 未指定审核附件时，不再查询或清除后台审核附件，避免首版尚无审核资料触发 `No data`。显式附件操作的错误仍会正常报出。
- `fastlane/Preview.html` 的截图会嵌入为预览缩略图，避免浏览器对本地跨目录图片的读取限制。上传仍使用完整尺寸 PNG。

可离线检查：`bundle exec ruby fastlane/verify_review_attachments.rb`。
