# 职责拆分记录

## 原则

文件长度是阅读约束，不是职责边界。`part` 和针对同一个 State 的扩展仍共享私有状态，不能当作独立模块。分阶段提取可测试的业务流程，保留现有 Riverpod + Freezed 体系，不改变界面和文件语义。

## 第一阶段：保存与导出

- `documents/document_save_service.dart`：准备不可变的保存计划，决定是否需要资源收集，执行原子写入或带资源的另存为。复用原有 `DocumentResourceService`，不复制其冲突检测、资源引用更新与回滚实现。
- `export/document_export_workflow.dart`：捕获导出源快照，统一文件名/扩展名/MIME，先校验目标再渲染，最后申请目标访问并发布。通过独立的目录访问能力接入平台权限，不持有 Widget、BuildContext 或导航器。
- `home/home_save.dart`：保存入口的界面适配，包括选择目标、展示资源问题、授权/重试/冲突决策及更新当前编辑器。
- `home/home_export.dart`：导出入口的界面适配，包括选项面板、文件选择器、系统分享和结果提示。
- `home/home_file_actions.dart`：保留通用操作门禁与打开文件入口。

这两个 home 文件暂时仍属于主页面的 `part` 库；这是界面适配层的整理，并不代表已经消除了主页面超级状态对象。真正新增的隔离边界是保存服务与导出流程，可直接以文件系统、渲染替身和目录访问能力进行测试。

### 保留的行为约束

- 导出快照在打开异步面板前获取，目标路径在昂贵渲染前检查，最终发布仍由原有目标写入器再次校验。
- 权限取消、资源缺失与渲染失败不产生缺损输出；页面关闭后不继续发布导出文件。
- 移动端系统分享/保存仍由界面适配层选择，分段 PNG 的文件名和 MIME 对应 ZIP；桌面端保留原有格式行为。
- 编辑控制器、焦点、撤销栈、文档会话及滚动控制器的归属和生命周期保持原样。

### 验证入口

```sh
flutter test --no-pub test/documents/document_save_service_test.dart test/export/document_export_workflow_test.dart
flutter test --no-pub test/export_flow_test.dart test/mobile/mobile_export_flow_test.dart test/save_as_conflict_test.dart test/resource_write_reliability_test.dart test/autosave/autosave_test.dart test/document_transaction_test.dart test/editor_history_modes_test.dart
```

## 第二阶段：底栏与页面订阅

- `widgets/workbench_status_bar.dart` 是独立 ConsumerWidget。光标位置、保存状态、字数/导出/资源进度、停止操作分别由局部子组件订阅；底栏不依赖主页面 State 的私有方法或字段。
- `providers/workbench_editor_provider.dart` 投影页面需要的内容与布局字段，不维护或持久化第二份可写的编辑状态。光标、设置分类和替换输入的变化不通知整个工作台。
- 主页面不再订阅全部自动保存状态；冲突提示只订阅当前文档是否冲突。资源拖放层只订阅忙碌和悬浮状态，不因每一次进度变化重建正文。
- 编辑控制器、行号索引、选区和撤销控制器仍由原有页面持有。移动端左右避让、24px 底栏高度、字体、按钮和文字布局保持原样。
- 隔离回归以实际应用验证：移动光标、保存状态变化及导入进度变化后，编辑器 Widget 实例保持相同，底栏可见信息更新，撤销控制器及选区保持稳定。内容和视图模式变化仍通知工作台。

```sh
flutter test --no-pub test/workbench_status_isolation_test.dart test/mobile/mobile_layout_test.dart test/mobile/mobile_cutout_area_test.dart test/linked_scroll_app_test.dart test/editor_history_modes_test.dart
```

第二阶段定向回归共 43 项通过，覆盖底栏隔离、搜索高亮、输入与撤销、分屏、写作模式、文档会话、大纲和移动端安全区域；静态检查与全库格式检查通过。未进行五端实机验证。

## 第三阶段：工具栏与文档列表

- `widgets/workbench_toolbar.dart` 完整接管工具栏布局、撤销能力及忙碌/视图/展开状态的局部订阅。页面通过 `WorkbenchToolbarActions` 提供业务操作，不把 State 或 WidgetRef 传入组件。移除原 `home_toolbar.dart` 的 `part`。
- `widgets/markdown_toolbar_strip.dart` 独立处理 Markdown 语法控件及宽度分配，不读取主页面状态。保留原有语法顺序、展开入口和国际化文案。
- `widgets/opened_documents_list.dart` 独立订阅文档集合与选中项，负责列表、右键/长按/更多按钮及忙碌时禁用。文档切换、操作门禁、错误展示和菜单命令仍由业务适配层处理，保留原有按钮与外层激活路径。
- 主页面及侧栏适配层只订阅当前文档 ID。非当前文档从列表移除，不再仅因为文档集合变化重建编辑器；选择发生变化时仍重建对应文档的编辑视图。
- 侧栏外框、资源/大纲/工作区树的组合暂时仍由 `home_sidebar.dart` 等适配层负责，尚未完成整片侧栏的独立化。

本轮独立组件/订阅隔离测试 4 项通过；首批布局与编辑回归 31 项通过；工作区、菜单、重命名及移动端操作回归 27 项通过。它们包含重复执行的既有隔离用例，不作为互不重复的测试总数相加。未进行五端实机验证。

```sh
flutter test --no-pub test/workbench_components_test.dart test/workbench_status_isolation_test.dart
flutter test --no-pub test/widget_test.dart test/mobile/mobile_layout_test.dart test/editor_history_modes_test.dart test/marker_toolbar_button_test.dart test/sidebar_document_label_test.dart
flutter test --no-pub test/folder_management_ui_test.dart test/folder_transactions_ui_test.dart test/current_document_workspace_test.dart test/workspace_context_menu_test.dart test/mobile/mobile_resource_menu_test.dart test/workflow_mobile_ui_test.dart
```

## 第四阶段：侧栏外框与工作区组合

- `widgets/workbench_sidebar.dart` 接管侧栏宽度、面板导航、折叠按钮、设置入口与移动端避让；面板选择在组件内订阅，主页面不再因侧栏导航状态变化而重建。
- `widgets/sidebar_files_panel.dart` 接管已打开文档/工作区树的组合、查找入口及工作区返回入口。根目录、树显示和当前路径由该组件订阅，文件操作与文档切换仍通过回调进入原有业务流程。
- `widgets/sidebar_document_panels.dart` 将大纲和图片资源的视图数据订阅与编辑控制器监听放在局部组件中。大纲在没有滚动定位值时直接跟随选区，有滚动定位值时优先使用该值；不依赖主页面因光标变化重建。
- `providers/sidebar_layout_provider.dart` 统一派生写作模式与已保存折叠偏好得到的展开状态，不新增可写偏好副本。
- `home_sidebar.dart` 缩为操作回调适配，`home_sidebar_navigation.dart` 保留快速打开与滚动定位操作；不再负责侧栏界面构造或订阅面板状态。外框、目录树和资源面板保持惰性挂载，不为隐藏面板启动加载。

独立验证涵盖：折叠/展开后保留面板选择、忙碌禁用、设置入口、大纲选区与滚动定位优先级、切换三种侧栏时编辑器实例和撤销控制器保持稳定。原有五端布局变体、工作区选择、图片导入、重命名和右键菜单回归继续验证业务回调。未进行五端实机验证。

```sh
flutter test --no-pub test/workbench_components_test.dart test/workbench_status_isolation_test.dart
flutter test --no-pub test/sidebar_switch_test.dart test/mobile/mobile_layout_test.dart test/mobile/mobile_cutout_area_test.dart test/outline_follow_test.dart test/current_document_workspace_test.dart
flutter test --no-pub test/widget_test.dart test/folder_management_ui_test.dart test/folder_transactions_ui_test.dart test/workspace_context_menu_test.dart test/resource_ui_test.dart
```

## 第五阶段：搜索与设置导航状态

- `providers/editor_search_state_provider.dart` 用 Riverpod + Freezed 单独管理搜索面板开关、替换行、查询/替换文本及匹配选项。字段已从 `EditorState` 删除，不通过桥接、别名或双向同步保留两份状态。
- `providers/settings_navigation_provider.dart` 用类型明确的 `SettingsSection` 管理会话内设置导航，取代原来的整数 `settingsPage`。移动端碰到快捷键分类仍显示通用页，保留原有行为，不增加持久化设置。
- `EditorState` 从 21 个字段缩减为 12 个；同时移除未使用的旧 `sidebar` 字段，侧栏展开偏好继续唯一保存在现有主题设置中。
- `workbenchEditorProvider` 不再包含搜索字段。搜索高亮使用自己的派生投影，替换文本和替换行显隐只影响搜索栏；设置页导航不修改文档或布局状态。
- 搜索栏直接监听编辑器文本/选区，更新匹配请求与当前匹配计数，替代原来对整个编辑状态的附带订阅。替换编辑控制器时解除旧监听，销毁时释放监听。
- 外部更新搜索条件时同步输入框；文本相同不重新赋值，因此保留用户选区和输入法组合区。关闭/重新打开搜索保留查询、替换文本及选项，仍由页面负责预览模式切换、焦点与替换命令。
- 设置页仅订阅仍由编辑器拥有的字号/衬线选项及新的导航状态；Freezed 代码通过生成器更新。

验证重点为状态隔离、关闭/重开、外部条件更新、输入法组合区、选区/文本变化后的计数、正则替换、失效替换确认、搜索高亮、设置滚动与移动端快捷键隐藏。未进行五端实机验证。

```sh
dart run build_runner build --build-filter='lib/src/providers/editor_provider.freezed.dart' --build-filter='lib/src/providers/editor_search_state_provider.freezed.dart'
flutter test --no-pub test/editor_search_state_test.dart test/workbench_status_isolation_test.dart test/workbench_navigation_search_ui_test.dart test/editor_search_test.dart test/search_advanced_test.dart
flutter test --no-pub test/settings_scroll_frame_test.dart test/widget_test.dart test/mobile/mobile_layout_test.dart test/editor_history_modes_test.dart
```

## 第六阶段：文档与编辑布局分离

- `providers/editor_layout_provider.dart` 使用 Riverpod + Freezed 唯一管理字号、预览衬线字体、视图模式、语法面板展开状态和分屏比例。五个字段已从 `EditorState` 及其生成代码中移除，后者剩余正文、已保存正文、路径、恢复/忙碌状态和光标位置七个字段。
- 工作台分别订阅文档投影与布局；工具栏只订阅必要的模式/展开值，设置页订阅布局中的字号/衬线值。快捷键、搜索转入分屏、写作模式、Esc 关闭语法面板及分屏拖动均更新布局状态。
- `DocumentSessions` 仍是按文档保存模式/比例的持久化来源。加载文档时先更新内容与选区，再通过 `restoreDocumentView` 应用该文档的模式/比例，仍处于原有切换/恢复保护范围内；缺少元数据时继承当前值。
- 不修改草稿、文档列表或会话存储格式。不额外持久化字号、衬线字体或语法面板展开状态，它们仍保留原来的应用运行期生命周期；恢复文档视图不重置这些全局运行期选项。
- 文本/撤销/焦点/滚动控制器保持原有归属，模式切换、预览调度及会话捕获监听已切到布局状态。

三组回归分别通过 17、16、35 项，包含重叠执行的既有用例，不叠加为独立测试总数。新增隔离测试确认布局不修改正文、脏状态、路径或光标；实际应用测试确认每份文档的选区、滚动、模式和分屏比例在切换及重启后恢复。静态与格式检查通过，未进行五端实机验证。

```sh
dart run build_runner build --build-filter='lib/src/providers/editor_provider.freezed.dart' --build-filter='lib/src/providers/editor_layout_provider.freezed.dart'
flutter test --no-pub test/editor_layout_state_test.dart test/document_session_ui_test.dart test/document_session_test.dart test/mobile/mobile_path_restore_test.dart test/workspace_test.dart
flutter test --no-pub test/workflow_mobile_ui_test.dart test/editor_history_modes_test.dart test/preview_render_scheduling_test.dart test/workbench_status_isolation_test.dart
flutter test --no-pub test/widget_test.dart test/outline_follow_test.dart test/outline_workbench_test.dart test/scroll_performance_test.dart test/mobile/mobile_layout_test.dart test/marker_dialog_escape_test.dart test/document_pane_spacing_test.dart
```

## 第七阶段：工作区存储与磁盘职责分离

- `WorkspaceStore` 接管会话 JSON 编解码、有序写入、大文本后台编码，以及移动端沙盒路径与图片引用恢复；存储键和数据格式不变。
- `WorkspaceDiskService` 接管文件删除检查和脱离磁盘后的图片引用重写，不修改实时列表。
- 工作区状态模型独立为 `workspace_state.dart`；原 provider 导出模型，既有调用接口不变。`WorkspaceNotifier` 从 344 行缩减到约 210 行，保留列表、排序、选中状态与异步结果的过期检查。
- 新增异步资源重写期间继续编辑的回归测试，确保旧磁盘结果不会覆盖新正文。
- 验证覆盖工作区存储、移动端路径恢复、文档会话和文件夹事务；未进行五端实机验证。

## 第八阶段：资源底层服务组合

- `resource_models.dart` 独立承载输入、结果、取消、错误与进度模型，原门面重新导出，保留现有调用路径。错误到问题记录的转换由模型负责，收集流程不再访问错误私有字段。
- `ResourceImageReader` 负责文件/字节读取、50 MB 限制、实际图片格式识别和原有解码验证回调。
- `ResourceDownloader` 负责 HTTP(S) 下载、跳转验证、超时、流式大小限制与取消清理。
- `ResourceAtomicWriter` 负责目标路径写入串行化、临时文件、发布前冲突检查及失败清理。预期内容仍通过异步上下文隔离；`updateExistingDocument` 继续调用门面的虚方法 `atomicWrite`，保留子类故障注入和覆写行为。
- `DocumentResourceService` 继续作为兼容门面，从 388 行降至约 200 行；图片操作 part 从约 345 行降至 203 行。图片导入、资源清单、收集事务与归档协调尚保留，后续继续按依赖拆分，不声称资源模块已完全独立。
- 两组共 77 项回归通过：47 项服务/权限/工作区测试，以及 30 项资源界面、移动端菜单、保存与导出流程测试。覆盖网络跳转/取消、保存冲突/重试、资源回滚、工作区整理、ZIP 打包、拖放/粘贴、缺失图片修复及失败重试。静态分析、格式与差异空白检查通过；未进行五端实机验证。
- 图片压缩已由独立的 `image_optimizer.dart` 在后台 isolate 执行，本阶段保留其边界与行为。

## 第九阶段：资源事务与归档流程分离

- `ResourceCollectionWorkflow` 独立负责图片引用收集、下载/导入调度、进度与取消回滚。
- `ResourceCopyWorkflow` 独立负责暂存副本、目标目录归属检查、资源发布、最后发布正文与失败回滚。
- `ResourceArchiveWorkflow` 独立负责 ZIP 暂存、工作区附件收集、引用重写、后台压缩与归档发布。删除原 archive part，打包流程不再放在库存扫描 part。
- 依赖由导入、归档与副本接口和读写回调显式传入；工作流不导入门面或访问门面私有状态，仍经由门面虚方法执行资源操作，保留覆写与故障注入能力。
- 文件名净化、摘要、清单读取、安全目录检查和排他文件分配统一到 `ResourceAssetStore`；路径与 Markdown 引用工具独立为 `resource_paths.dart`，原门面继续导出旧 API。
- 剩余 document part 约 186 行，保留重命名和受清单保护的回滚；库存 part 约 181 行。后续可独立这些职责，本阶段不扩大事务行为改动。
- 两组共 62 项回归通过：51 项服务、保存、导出与工作区整理测试，以及 11 项权限、移动端资源菜单与五端布局重命名测试。静态分析、格式与差异空白检查通过；未进行五端实机验证。

## 第十阶段：资源服务去除业务 part

- 图片导入与受清单保护的回滚移至 `ResourceImageImporter`；读取、目录和原子写入经回调传入，继续走门面虚方法。
- 目录归属与安全检查独立为 `ResourceDirectoryResolver`。删除只写入/清空而没有任何读取路径的目录缓存与无效 stat 采集；每次解析仍重新检查目录及清单，不缓存权限或存在性结果。
- `ResourceInventoryService` 负责扫描、未使用资源判定及移入回收站。清理前仍经门面的 `unused` 覆写重新校验，继续保护相邻文档、打开草稿和被外部修改的资源。
- `ResourceRenameWorkflow` 负责同目录重命名、清单归属变更、引用重写和失败恢复，写入仍由门面回调执行。
- 删除资源服务的最后三个业务 part（主页面资源操作适配层仍保留）；`DocumentResourceService` 为约 160 行兼容门面，独立组件不导入门面、不共享私有字段，原 public API 与子类故障注入保持有效。
- 两组共 77 项回归通过：51 项服务/权限/保存/工作区测试和 26 项资源界面、移动端菜单与五端布局重命名测试，覆盖导入、去重、取消回滚、另存为、ZIP、文件写入、拖放、粘贴及重试。静态分析、格式和差异空白检查通过；未进行五端实机验证。

## 第十一阶段：文档协调、五端导出、订阅与异常回归

### 主页面协调

- `DocumentLifecycle` 接管打开、重复打开去重、选中切换和关闭/删除的列表协调。主页面保留弹窗、编辑控制器与视口恢复，通过回调连接，避免把 UI 生命周期和业务 IO 混在一个类中。
- 打开失败不改动当前草稿；异步读取后检查页面存活并再次去重。关闭确认之后重新检查文档路径/正文，防止确认期间的新编辑被关闭或删除；允许自动保存仅更新 baseline 后正常关闭。回收站失败不删除列表项。
- 自动保存内部、冲突弹窗和窗口退出循环仍保留原有实现，本阶段不声称主页面已完全去除业务协调。

### 五端导出

- PDF/PNG/HTML 的磁盘导出、移动端系统分享和系统文件面板共用 `DocumentExportWorkflow` 的源目录授权、快照渲染、非空校验及交付前存活检查。
- 桌面路径仍在渲染前预检、写入前复检，目标授权后再次检查页面存活。移动端不再直接单独调用渲染器；离开页面或授权取消后不弹出迟到的分享面板。
- 本阶段统一的是流程和错误保护；原生渲染、系统分享及文件面板保留平台适配。MD/ZIP 源文档打包仍使用独立资源归档流程。

### 状态订阅

- `MarkerApp` 仅订阅主题模式与语言，侧栏宽度/展开和高亮设置不再重建应用根节点。
- 工作台只订阅编辑用到的高亮、写作、智能输入和段落聚焦值，写作工具条仅订阅其两个选中状态。压缩参数和导出样式不再使编辑器无效重建。
- 自动化测试检查实际 MaterialApp 对象未因侧栏宽度变更被替换；编辑器控制器保留，图片/导出偏好变更不替换编辑器 widget。侧栏宽度变化仍正常触发布局重排。

### 文件异常与验证

- 新增 10 项文档生命周期测试：读权限失败、读取中退出、并发重复打开、选中顺序、取消关闭、回收站失败、确认期间修改正文、正常关闭、确认期间退出及保存后关闭。
- 新增 19 项导出流程测试：五个平台参数 × 三种格式的交付元数据/授权，以及授权期间退出、渲染期间退出、目标权限撤销、空结果和超时的阻断。平台参数用例验证共享流程，不能代替原生实机渲染检查。
- 三组最终回归分别通过 54、34、10 项；最后一组与第一组有 8 项重叠，不相加报告为独立总数。包含会话恢复、撤销、实际移动端分享/文件面板适配、自动保存、磁盘删除、移动端外部打开及搜索。静态分析、格式和差异空白检查通过。未启动虚拟机或进行五端实机验证。

## 后续阶段

1. 继续逐步拆分主页面的磁盘同步、保存冲突和窗口退出协调，保留已抽离的文档生命周期边界。
2. 根据实际重建与帧耗时继续优化编辑和预览的局部订阅，避免仅为减少行数进行拆分。
3. 检查独立服务之间的并发边界，补充必要的文件操作故障回归，保留现有门面覆写测试能力。
4. 将原生导出任务移出窗口配置文件，最终逐步去除主页面业务 `part`。
