# 文件操作可靠性与导出一致性

## 文件操作可靠性

同一 `DocumentResourceService` 内，同一规范化路径的原子写入排队执行；Windows 路径键不区分大小写。不同文件不必互相等待。期望的磁盘文本属于各自的异步保存请求，不再通过共享字典传递，避免并发请求交错时丢失校验。

发布前重新检查符号链接与磁盘文本。已存在文档被删除时保存失败，由现有删除同步流程处理，不创建备份、不复活已删除文件。磁盘内容被外部程序修改时保留冲突；失败写入不影响后续重试。临时文件清理失败不覆盖原始保存异常，也不会把已成功发布的文件误报为失败。

另存为会在整理资源前记录目标内容，提交时校验目标；目标被外部修改、删除或新出现同名文件时停止，不覆盖新内容。

新增回归包括：交错保存的独立预期、同路径写入顺序、失败后再次保存、等待期间文件删除、符号链接替换，以及另存为期间目标被修改/删除/创建。原有自动保存、重命名、工作区整理、引用更新与失败回滚测试继续覆盖各自事务。

边界：这是进程内服务的串行化和提交前冲突检测，不是对其他进程的排他锁；不声称能阻止外部程序恰好在最后检查与操作系统重命名之间写入。

## 导出一致性

- PDF 统一 A4、四周各 18 mm，CSS 内容宽度为 174 mm（约 657.64 CSS px）。Windows、macOS、Linux 及移动端在原生分页或克隆 HTML 前调用同一打印准备函数。
- 公式按实际可用宽度重算字号并重新测量，修正窄版面下字体取整造成的剩余溢出。使用实际行盒而非视觉 transform，避免高度与分页信息不一致。宽表格与 Mermaid 保留已有宽度限制、字体和样式预设。
- 图片最多 4 路加载，按解析后的 URI 去重，保持文档中的图片顺序。下载有单图超时和整批 60 秒预算；总嵌入预算计入重复引用的输出体积。失败时不输出缺图文件，并等待已开始的工作结束，不遗留仍在工作的下载任务。
- 图片和链接替换限定为生成的 HTML 元素属性，不改写代码示例中同名的内部占位文本。
- 导出错误使用用户实际语言；临时目录清理错误不遮盖真正的渲染错误。

固定回归命令：

```sh
flutter test --no-pub test/resource_write_reliability_test.dart test/save_as_conflict_test.dart test/autosave/autosave_test.dart test/document_transaction_test.dart test/folder_transaction_test.dart test/workspace_plan_test.dart test/export test/document_export_test.dart test/document_exporter_test.dart test/export_destination_test.dart test/export_flow_test.dart test/mobile/mobile_export_flow_test.dart
FLUTTER_ROOT=/path/to/flutter bash scripts/ci/test-macos-export.sh
```

macOS 原生验证使用应用实际渲染器，检查长表格分页、脚注、可复制中英文、文档尾部、浅深色 PNG 和标准/紧凑/阅读三种样式字号；另用 WKWebView 测量 1280、794、658、420 px 及 A4 内容宽度下的超宽公式、表格和 Mermaid。复杂 PDF 样例为 138 页。

本次未使用本机虚拟机。其他平台的交互与公共逻辑由 Flutter 回归覆盖；Windows/Linux/iOS/Android 原生打印结果需对应平台 CI 或实机确认。统一尺寸和样式不意味着不同原生浏览器的所有分页结果逐像素相同。
