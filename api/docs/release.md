# Workbench Kit 0.2.0-rc.4 验证与分发

2026-12-15 · Windows 11 x64 · [GitHub 预发行版](https://github.com/HunterWhiteMGXG/workbench_kit/releases/tag/v0.2.0-rc.4) · [在线组件目录](https://hunterwhitemgxg.github.io/workbench_kit/) · [API](https://hunterwhitemgxg.github.io/workbench_kit/api/) · [RC3 历史记录](release-rc3.md)

## 本版变化

新版首页可以直接操作十个组件。按 Ctrl+K 搜索组件、调整属性或切换 API 文档。原有的[工作台](https://hunterwhitemgxg.github.io/workbench_kit/?page=workspace)和[多面板编辑器](https://hunterwhitemgxg.github.io/workbench_kit/?page=studio)仍可直达。表格增加鼠标拖选、初始选区、行号、自定义单元格和高度选项。已有构造参数保持兼容，详见[接入与迁移](components.md)。

## 功能与构建

按不同用例合计 **118 项**。重复执行、浏览器脚本、操作系统输入、语音与性能采样另计。

| 测试 | 结果 | 检查内容 |
| --- | ---: | --- |
| [核心库](../test/) | 78 / 78 | 包含[表格](../test/grid_test.dart)鼠标拖选、初始选区、适配器文本与渲染内容分离 |
| [示例](../example/test/) | 33 / 33 | 新增 11 项[目录用例](../example/test/lab_test.dart)，检查中英文、主题、窄屏、放大字号、示例状态、代码和导航 |
| [Windows 原生集成](../example/integration_test/assignment_test.dart) | 4 / 4 | 同名指派、资源切换、万节点滚动、跨面板编辑和布局恢复 |
| [独立宿主](../tool/check_examples.dart) | 3 / 3 | 从文档提取代码，在空白 Flutter 工程验证选择器、树和命令 |

Flutter 3.44.9 / Dart 3.12.2 与 Flutter 3.50.3 / Dart 3.14.3 均通过静态分析、核心与示例测试、Windows x64 和 Web Release 构建。核心库 LCOV 分别为 2538 / 2721 和 2536 / 2719 行，约 93.27%。使用 Dart 3.14.3 生成一个公共库的 API 文档，0 个警告，0 个错误。Windows 和独立宿主集成在本机使用 3.44.9 运行。[持续集成](../.github/workflows/verify.yml)在两个版本分别执行同一组集成检查。

## 浏览器与输入

两个 SDK 的 Web Release 均通过 [Chrome 和 Edge 检查](../tool/check_web.cjs)。每次运行组合输入 10 轮，前九轮取消，最后按部门选择并核对 p-04。无障碍模式覆盖版本标记、快速开始、鼠标拖选、十个组件的预览和 API、Ctrl+K 搜索，以及重命名、重试、命令、浮层翻转和树导航。

复测时发现「快速开始」的安装命令在浏览器无障碍树中只显示为无内容的禁用输入框。改用支持文本选择的普通文字，再从浏览器语义树中读取安装标签和导入语句。两种浏览器均通过该回归检查。

按 Pages 子路径 `/workbench_kit/` 预演，逐项打开十个 `?component=` 链接，检查 390 像素宽的选择器、工作台、多面板和表格 API 文档。静态资源均可加载。

## Windows 原生输入与讲述人

- [微软拼音](benchmarks/rc4/pinyin-windows.json)在 Flutter 3.44.9 Profile 下连续通过 10 轮。简拼 `zw` 在本机一度首选「作为」。最终使用全拼 `zhangwei`，展开候选并提交「张伟」，再用方向键和回车选择设计组。每轮都有有效组合范围，一次非空查询和一次选中回调。候选顺序依赖输入法词库。选错字或窗口失焦的尝试未计入通过轮次。
- 讲述人使用 Flutter 3.50.3 Windows Release。通过本机系统输出和离线转写核对语音内容，结合测试窗口检查焦点和保存结果。转写存在同音字，以下按语义记录。复测步骤见[示例说明](../example/README.md)。未保存录音到仓库。
- **选择器**　首次失败时提示加载失败和重试。回车后读到林静、产品组、已选中、第一项、共九项。模拟延迟先提示加载中，随后读出当前项。空结果时提示没有匹配的结果。
- **同名与停用项**　讲述人区分研发组和设计组的张伟。越过第五项时提示已跳过不可用选项、张伟已停用，接下来读出陈可、设计组、第六项、共九项。
- **焦点与保存**　确认设计组后，Shift+Tab 返回树。首页封面、启动图、再回首页封面，三个时点显示的负责人 ID 分别为 `p-04`、`p-02`、`p-04`。
- **树和重试**　设计稿的收起与展开均有语音。失败场景下重新展开时提示加载失败和重试。按 Enter 恢复后，可以向下进入已选的首页封面。讲述人开启扫描模式时用 Insert+3 把下一次方向键交给应用。

## 性能与回收

以下结果是同机 Windows Profile 与 Web Release 的实测值。时间单位为毫秒。每行列出三轮 p95。复现步骤见[示例说明](../example/README.md)。

| 测量内容 | 第一轮 | 第二轮 | 第三轮 |
| --- | ---: | ---: | ---: |
| [万节点树构建](benchmarks/rc4/tree_scroll.json) | 1.162 | 1.192 | 1.056 |
| 万节点树光栅化 | 1.229 | 1.079 | 1.064 |
| [选择器打开](benchmarks/rc4/select_profile.json) | 7.911 | 7.626 | 8.036 |
| 方向键移动 | 6.621 | 6.391 | 6.985 |
| [Chrome 有窗口呈现间隔](benchmarks/rc4/chrome-present.json) | 8.395 | 8.373 | 8.332 |

原生测试使用 Flutter 3.44.9。树每轮 150 帧，选择器每轮 100 次。首次选择器采样因窗口最小化而暂停，表中使用完整重跑的数据。两批分别跟踪 180 和 360 个对象，输入焦点交接后均有 0 个被跟踪对象仍可达。

[模拟检索](benchmarks/rc4/search_latency.json)交替测试 80 ms 和 600 ms 的服务延迟，各取 20 个样本。含 200 ms 防抖的总延时 p95 分别为 327.212 和 842.445 ms。服务响应到结果帧结束的 p95 分别为 17.922 和 18.411 ms。测试不含网络和输入法选字时间。

Chrome 159.0.8154.58 的[呈现反馈](../tool/check_presentation.cjs)采用 Flutter 3.44.9 Web Release，每轮滚动 300 行，分别取得 298、297、296 个间隔，p95 均低于 20 ms。另存有 Flutter 3.50.3 下 [Chrome](benchmarks/rc4/alt-web-scroll-chrome.json) 和 [Edge 159.0.4402.55](benchmarks/rc4/alt-web-scroll-msedge.json) 无头模式的动画帧回调间隔。以上数据不包含显示器像素响应。

## 交付与边界

- Windows x64 示例未签名，需完整解压后运行 `workbench_kit_example.exe`。发布包需保留 `data/app.so` 和 URL 启动插件，排除调试内核和快照。Web 下载包使用本地 CanvasKit，解压后通过 HTTP 从站点根目录提供。Pages 使用 `/workbench_kit/` 前缀。
- 工作台数据、文件与布局仅在内存中保存。停靠限同一窗口的两个面板组。表格通过文本适配器编辑和传输 TSV，应用负责整批写入的一致性。
- 运行 `dart tool/prepare_release.dart` 在临时目录准备候选源码并执行 Pub 预检。结果为 0 条警告，退出码 0。主工程保留 `publish_to: none`，未上传 pub.dev。源码采用 [MIT](../LICENSE)，示例随附 [OFL](../example/assets/fonts/OFL.txt)、[Roboto 与 Roboto Mono](../example/assets/fonts/roboto_license.txt) 和 [Tabler 图标许可](../example/assets/fonts/tabler_license.txt)。
- V01 仍缺少[两位独立开发者的试用记录](trial.md)。内部空白工程测试单列。正式发布前还需核验包名和发布者身份。尚未验证其他桌面系统、移动端或 WebAssembly。
