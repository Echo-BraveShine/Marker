# Ubuntu Snap Store — Marker Document

已注册 Snap 名称：`marker-document`。显示名称：Marker Document。

## 配置发布凭据（一次）

在已登录 Snapcraft 的电脑执行：

```sh
snapcraft export-login --snaps=marker-document --channels=edge,beta,candidate,stable --acls=package_access,package_push,package_release marker-snap.credentials
```

将生成文件的**完整内容**添加到 GitHub 仓库 Settings → Secrets and variables → Actions → Repository secrets：

`SNAPCRAFT_STORE_CREDENTIALS`

凭据不提交到仓库，不粘贴到聊天或 Actions 日志；保存后删除临时文件。凭据过期后重新生成。

## 运行

Actions → **Ubuntu Snap Store** → Run workflow：

- `publish=false`（默认）：只构建并保存 amd64/arm64 安装包，不上传。
- `publish=true`：上传到指定 channel，初次建议 `edge`。
- 推送 `v*` 标签：自动构建并上传 **edge**，不会直接替换 stable。
- 版本来自 `pubspec.yaml`，例如 `1.2.3+7`，不需要另填版本号。
- 两个架构均构建完成才开始上传；商店上传不具备跨架构事务性，第二个上传失败时须补传。

正式发布前，在 Ubuntu 安装并核对：

```sh
sudo snap install marker-document --edge
# 访问 U 盘等移动存储时，需用户手动连接该接口。
sudo snap connect marker-document:removable-media
marker-document
```

检查本地文档打开、拖放、自动保存、中文字体、网络图片、Mermaid、PDF/PNG/HTML 导出及深浅主题。
采用 strict 隔离：home 接口不等同于整个磁盘权限；隐藏文件、home 目录外文件仍可能受限，需要通过系统文件选择器/portal 或相应接口处理。
商店审核或接口权限问题不能以 GitHub 构建成功替代验证。

验证无误后可在 Snapcraft Dashboard 将已验证 revision 晋级 stable，避免再次编译。
Dashboard 内补充截图、隐私政策、支持链接和商店文案。

## 实现

- `.github/workflows/ubuntu-store.yml`：独立发布流程，Ubuntu 24.04 双架构。
- `snap/snapcraft.yaml`：core24 + GNOME 桌面集成，打包 WebKitGTK 等运行依赖。
- `scripts/prepare_snap.py`：校验发布产物，复制完整 bundle，设置版本。
- Flutter 版本使用 `.fvmrc`；ARM64 延用现有工作流的固定版本 SDK 初始化方式。

本地 macOS 仅能检查配置和测试暂存逻辑，实际 Snap 构建、隔离运行及上传须由 Linux Actions/设备验证。
