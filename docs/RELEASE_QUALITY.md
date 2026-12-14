# 发布前质量检查

## 一次执行，保留证据

在项目根目录运行：

```sh
python3 scripts/quality/release_check.py --performance --native-macos
```

默认执行锁定依赖解析、Dart 格式、静态分析、全部 Flutter 回归，以及 `scripts/tests` 中的打包检查。`--performance` 开启固定长文档压测；`--native-macos` 在 Mac 上额外执行真实 WKWebView 的 PDF/PNG、版面几何和 Mermaid 检查。其他宿主会明确标为跳过，不启动虚拟机、不调用远端 Actions，也不上传商店。

可以使用 `--flutter /path/to/flutter` 指定 SDK。每步默认最多 1200 秒，可用 `--timeout` 修改。依赖解析失败时停止后续检查；其他检查失败时继续收集结果，最终返回非零状态。

每次结果写入 `build/release-quality/<时间-编号>/`，不会覆盖旧结果：

- `report.md`：检查状态、耗时、日志链接、性能采样和待实机验收项。
- `report.json`：相同结果的结构化记录，可供 CI 收集。
- 每步独立日志：保留完整错误及测试框架自身报告的跳过项。

报告显示通过，只表示本次所选自动化检查通过；不表示五端实机或商店审核通过。已存在的测试内部跳过项目，以对应日志为准。

## 三个专项的覆盖

| 专项 | 自动化证据 | 仍需人工确认 |
| --- | --- | --- |
| 长文档性能 | 固定 200/1000 节文档的输入、预览提交、模式切换耗时；一万个段落锚点的位置查询；滚动映射和异步布局回归 | 五端 Profile/Release 的实际输入延迟、滚动帧率、首次 Mermaid 展示和内存峰值 |
| 文件操作可靠性 | 原子写入、并发保存、外部修改/删除、另存为冲突、工作区整理、资源引用重写、权限失败、自动保存和沙盒路径恢复 | 已签名应用的真实系统授权、移动端文件提供器和进程回收、磁盘空间不足 |
| 导出一致性 | 图片下载失败/超时/预算、导出取消和清理、PDF/PNG/HTML 共享流程、脚注及表格公式语义；macOS 真实原生复杂导出 | Windows/Linux/iOS/Android 原生输出；系统分享；PDF 文本、页尾、边距和完整 PNG |

长文档压测使用 Debug 软件渲染，只记录比较数据，不设易波动的毫秒门槛，不将模拟 Mermaid 后端当成原生渲染性能。对比两次报告应使用相同 SDK、机器和负载。

## 固定导出样例

复用 `test/document_export_test.dart` 中的生成样例，避免另维护一份逐渐偏离实现的测试文档。`scripts/ci/test-macos-export.sh` 会生成浅/深色、复杂长文、三种预设及版面探针，再调用应用真实的原生导出实现。样例包括表格、公式、Mermaid、脚注、中英文和本地图片。网络图片的请求、失败与重试由隔离的网络回归覆盖，避免依赖公网可用性。

## 五端验收

按 [文件操作可靠性与导出一致性](FILE_AND_EXPORT_RELIABILITY.md) 中的五端验收清单执行。对同一份含工作区图片的文档检查：

1. 新建工作区、导入重复图片、改名、外部修改/删除、关闭重开。
2. 分屏输入与双向滚动，图片加载前后定位和大纲跟随。
3. 导出三个格式及三种预设：完整尾部、脚注、公式、长表格与 Mermaid；检查网络失败后可重试。
4. 从商店包安装后重做权限、系统打开、分享和重启恢复，不以源码运行结果代替。

把设备型号、系统、版本、架构和结果附到对应发布记录。报告中的 pending 项不会因公共 Flutter 测试通过自动消失。

## 一键准备发布产物

```sh
python3 scripts/quality/prepare_release.py
```

默认先执行上述完整质量检查与长文压测（Mac 含原生导出），再验证所有平台/语言的截图，顺序调用 Parallels 的 Windows MSIX、Ubuntu Snap 构建脚本，最后校验真实包内容及版本并汇总校验和。Windows 使用 `pubspec.yaml` 推导的商店四段版本，Snap 保留三段版本和构建号。Ubuntu 默认复用现有 `marker-build-2404` 容器，不替换虚拟机操作系统。

结果保存到独立的 `dist/release-ready/<版本-编号>/`：两种商店包、`SHA256SUMS.txt`、`release.json`、`release.md` 及检查日志。发布失败返回非零状态并保留报告，不误报产物已就绪。没有实现自动提交商店，避免把准备操作和线上发布绑定。

仅准备单个平台可以传 `--target windows` 或 `--target linux`。已有明确的成功构建目录时可以复用：

```sh
python3 scripts/quality/prepare_release.py \
  --windows-artifacts dist/local-vm/windows/store/<编号> \
  --linux-artifacts dist/local-vm/linux/store/<编号>
```

复用包要求原构建校验和有效、真实清单版本一致。脚本不以“最近的目录”猜测产物，也不宣称旧产物一定包含当前未提交代码。`--skip-quality` 仅用于单独验证打包流程，报告会保留 **quality pending**，不能用作完整发布通过凭据。

Mac 上读取 Snap 真实清单时，默认通过已运行的 Ubuntu 虚拟机内 `unsquashfs` 检查；要求现有 `MarkerValidation` 共享映射到项目 `build/vm-validation`。本机有 `unsquashfs` 时直接使用本机工具。检查后会删除临时的包副本，不安装或运行待检应用。

若刚运行完质量检查，可用 `--quality-report build/release-quality/<编号>/report.json` 显式复用成功报告，避免立即重复执行；失败或尚未完成的报告会被拒绝。完整报告与日志会复制进发布目录。复用记录保留原报告路径，仍需确认报告对应的代码与待发布代码一致。

## 本轮验证（2026-12-12，macOS ARM64 / Flutter 3.44.9）

- 格式、静态检查通过；Flutter 696 项通过、5 项条件跳过。
- Python 打包/发布检查 70 项，66 项通过、4 项宿主条件跳过；本轮新增工具回归另行通过。
- 长文档压测：一万锚点/一万查询 3.342 ms；约十万字符输入加首帧 101.046 ms、预览提交 511.297 ms、模式往返切换 600.724 ms。单次 Debug 采样，不作为设备性能承诺。
- macOS 原生导出通过：15 页普通、138 页复杂 PDF；脚注、可复制中英文、末尾完整；浅深色长 PNG、三种样式字体及表格/公式/Mermaid 几何检查通过。浅深色 Mermaid 原生渲染通过。
- 784 张截图检查通过；复用已构建的 Windows x64 MSIX、Linux ARM64 Snap，实际包清单版本及校验和通过。未重新构建这两个包，未上传商店。
- 其他平台原生表现及五端商店安装后的交互验收仍待对应设备确认。
