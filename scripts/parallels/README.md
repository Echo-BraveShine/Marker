# 本机 Parallels 构建

直接使用 Mac 上当前源码（包括尚未提交的修改），不依赖 GitHub Actions、账号凭据或 Artifact 配额。默认生成可提交商店的 Windows MSIX 和 Ubuntu Snap，复用本项目 GitHub Actions 的打包实现；不执行商店上传或发布。

## 用法

在项目根目录执行：

```sh
python3 scripts/parallels/build.py windows --vm 'Windows 11' --start
python3 scripts/parallels/build.py linux --vm Ubuntu --start
```

两个命令顺序执行，减少内存占用。`--start` 允许启动虚拟机；省略时遇到停止的虚拟机会退出。不会自动停止虚拟机。启动后需已登录用户且 Parallels Tools 能执行 `--current-user` 命令；如果尚未就绪，登录后重跑即可。

产物保存在：

- `dist/local-vm/windows/store/<本次编号>/Marker-Store-x64-<版本>.msix`
- `dist/local-vm/linux/store/<本次编号>/marker-document_<版本>_arm64.snap`（或 amd64）
- 同目录 `SHA256SUMS.txt`；Windows 还包含身份配置、清单和提交说明。

Windows 调用 `.github/release/windows-store.ps1`，包含运行库、MakeAppx 清单校验及最终包验证；版本使用 `scripts/windows_store.py` 从 `pubspec.yaml` 推导，与 Windows Store Actions 一致。该包为商店提交用未签名 MSIX，上传 Partner Center 后由商店签名，不是直接双击侧载包。发布前仍需完成商店审核要求。

Ubuntu 调用 `scripts/prepare_snap.py` 和 `sudo -n snapcraft pack --destructive-mode`，与 Ubuntu Store Actions 使用同一配方。仅打包虚拟机本机架构：Apple Silicon 上的 ARM64 Ubuntu 生成 arm64 Snap；如需 amd64，需使用相应 x86_64 构建环境。不会将 ARM64 包误标为 x64。

保留便携包选项：加 `--portable`，输出到 `dist/local-vm/<平台>/portable/<编号>/`。默认不再输出便携包。

## 预先准备

Parallels Tools 与至少一个可写共享目录必须可用。脚本自动读取虚拟机配置，优先使用 `MarkerValidation`，其次 `Home`，再选择其他可写共享；不会自动启用或扩大共享权限。

如果手动使用 Home，共享路径对应：

- Mac：当前用户 Home。
- Windows：`\\Mac\Home`。
- Ubuntu：`/media/psf/Home`。

若安装位置不同，可指定同一共享目录在两端的路径：

```sh
python3 scripts/parallels/build.py linux --start \
  --shared-root "$HOME" --guest-shared-root /mnt/psf/Home \
  --flutter /opt/marker-ci/flutter/bin/flutter
```

Windows 默认 Flutter 为 `C:\MarkerValidation\flutter-x64\bin\flutter.bat`，Ubuntu 优先使用 `/opt/marker-ci/flutter/bin/flutter`，否则使用 `$HOME/.local/share/marker/flutter/bin/flutter`，均可用 `--flutter` 替换，版本必须匹配 `.fvmrc`。

Windows 需要 Visual Studio C++ 桌面开发组件、Windows SDK（含 x64 MakeAppx）、Python 3、Git、CMake、NuGet（应在 PATH）。Windows ARM 虚拟机需具备 x64 Flutter 与 C++ 编译能力，本脚本目前生成 x64 MSIX。

Ubuntu 商店打包要求 **Ubuntu 24.04**（Snap base 为 core24）、预装 `snapcraft --classic`，并为构建用户预先配置非交互 sudo；脚本不会修改 sudo 权限。`--destructive-mode` 会在构建虚拟机内安装依赖并改变环境，请使用专用构建 VM。Ubuntu 还需要 Python3、Git、tar，以及项目桌面 CI 使用的依赖，可在虚拟机内自行安装：

```sh
sudo apt-get update
sudo apt-get install -y clang cmake ninja-build pkg-config libfontconfig1-dev \
  libgtk-3-dev libwebkit2gtk-4.1-dev libstdc++-12-dev libsecret-1-dev \
  libjsoncpp-dev libcurl4-openssl-dev libgl1 libgl1-mesa-dri
```

首次构建需要联网获取 pub 与原生依赖；脚本不会下载 SDK、安装系统软件或修改共享目录配置。

## 检查与排错

增加 `--checks` 会在构建前执行静态分析与 Flutter 测试。只检查源码快照、不联系虚拟机：

```sh
python3 scripts/parallels/build.py linux --prepare-only
```

输入快照、工作脚本和构建日志位于 Mac 共享目录下 `.marker-vm-builds/<编号>/`。源码采用白名单打包，不含 `.git`、构建缓存、签名密钥或 Fastlane 账号配置。解压与编译在虚拟机本地临时目录执行，避免共享盘上编译产生符号链接和文件锁问题。

失败保留虚拟机工作目录供排错；成功删除本次虚拟机临时目录。Mac 侧快照与日志仍保留，可手动清理 `.marker-vm-builds`。每次输出独立目录，不覆盖之前产物；命令失败不会被报告为构建成功。

Windows 已完成虚拟机 Release 编译与 MSIX 打包、包校验。Ubuntu 已在现有 26.04 虚拟机内的隔离 core24 构建容器中完成 ARM64 Release 编译、Snap 打包和 SHA-256 校验；不需要替换现有虚拟机系统。

Windows 构建使用系统盘 `MarkerBuilds/<短编号>`，避免 MSBuild 260 字符路径限制。NuGet CLI 可放在 `%LOCALAPPDATA%/MarkerBuildTools/nuget.exe`（当前配置版本 6.14.0）；脚本检测不到时会在编译前退出。

## Ubuntu 首次准备环境

在 **Ubuntu 24.04 虚拟机终端** 中，从共享的项目目录运行：

```sh
bash scripts/parallels/setup-ubuntu.sh
```

脚本安装系统构建依赖、Snapcraft 和 `.fvmrc` 指定版本的 Flutter；sudo 密码只在 Ubuntu 终端输入。不会修改 sudo 权限策略，也不会自动升级 Ubuntu 系统。若现有虚拟机是 22.04，请先准备 Ubuntu 24.04 虚拟机。

随后在 Mac 执行：

```sh
python3 scripts/parallels/build.py linux --vm Ubuntu --start
```

若提示无法打开虚拟机会话，先在 Parallels 中登录 Ubuntu，确认 Parallels Tools 正常、共享目录可访问，再执行命令。若 sudo 检查失败，请先在 Ubuntu 终端执行 `sudo -v`；如果该环境的 sudo 凭据不能跨会话复用，需要在专用构建环境中配置管理员认可的非交互 sudo。

### Ubuntu 系统高于 24.04 时

可在虚拟机内使用独立的 Ubuntu 24.04 LXD 容器，避免在 26.04 上生成依赖不兼容的 core24 包：

```sh
python3 scripts/parallels/build.py linux --vm Ubuntu --start --linux-container marker-build-2404
```

该入口要求容器已经准备好 Ubuntu 24.04、Flutter 和 Snapcraft（容器内运行 `setup-ubuntu.sh`）。它通过 Parallels 的 root 执行能力传入源码并回收产物，不修改登录用户的 sudo 策略。构建失败保留容器内本次目录供排错。
