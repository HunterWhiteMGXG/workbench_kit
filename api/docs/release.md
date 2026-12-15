# Workbench Kit 0.2.0-rc.3 验证与分发

2026-12-14 · Windows 11 x64 · [MIT 许可证](../LICENSE) · [迁移要点](components.md) · [历史基线与验收用例](acceptance.md)

可在 [GitHub](https://github.com/HunterWhiteMGXG/workbench_kit/releases/tag/v0.2.0-rc.3) 下载候选版，或打开[在线工作台](https://hunterwhitemgxg.github.io/workbench_kit/?page=workspace)和 [API 文档](https://hunterwhitemgxg.github.io/workbench_kit/api/)。十个控件均可从 `package:workbench_kit/workbench_kit.dart` 导入。工作台业务数据、文件和布局保存在内存中。停靠支持同一个窗口的两个面板组。表格提供文本编辑和 TSV 传输，存储层负责整批写入的一致性。

## 本轮验证

全部 105 个功能用例通过，按不同用例计数。两套 SDK 重复运行的用例只计一次。性能脚本、浏览器脚本、对照实验和人工项目另列。

| 套件 | 结果 | 新增验证 |
| --- | ---: | --- |
| 核心库 | 76 / 76 | [选择器](../test/select_test.dart)、[树](../test/tree_test.dart)、[表格](../test/grid_test.dart)、[跨组件用例](../test/release_test.dart)，另含原有的菜单、命令、布局和表单测试 |
| 示例 | 22 / 22 | [多面板布局](../example/test/studio_matrix_test.dart)组合 360、800、1440 宽，紧凑与舒适密度，浅色与深色，中英文，共 24 种 200% 字号组合。逐项进入表单、属性和尺寸表 |
| Windows 集成 | 4 / 4 | [真实 Windows 宿主](../example/integration_test/assignment_test.dart)运行同名指派、切换文件、万级树、跨面板编辑与布局恢复。按键由测试框架提供 |
| 空白 Flutter 工程 | 3 / 3 | [从文档提取代码](../tool/check_examples.dart)，只用 path 依赖验证 WidgetsApp 中的选择器、树和命令。属于内部验证 |

核心测试在 Flutter 3.44.9 的 LCOV 结果为 2474 / 2657 行，约 93.11%。Flutter 3.50.3 对应 2472 / 2655 行，约 93.11%。内置前景色、次要文本色、强调色和错误色在浅深两组主题的三种默认底色上通过 4.5 倍对比度断言。自动化语义与对比度检查不能验证实际读屏体验。

| 环境 | 实测范围 | 结果 |
| --- | --- | --- |
| Flutter 3.44.9，Dart 3.12.2 | 核心与示例静态检查、76 + 22 个自动用例、4 个 Windows 集成用例、Windows x64 和 Web Release 构建 | 通过 |
| Flutter 3.50.3，Dart 3.14.3 | 相同静态检查、测试、Windows 和 Web 构建。独立目录安装并校验 SDK 的 SHA-256 | 通过 |
| Chrome 159.0.8154.58 | 两套 SDK 构建的 Web Release，普通画布及 Web 无障碍模式 | 通过 |
| Edge 159.0.4402.55 | Flutter 3.50.3 的 Web Release，普通画布及 Web 无障碍模式 | 通过 |
| Dart API 文档 | 3.12.2 自带 dartdoc 曾在预缓存上游注释时抛出 RangeError。改用 3.14.3 生成交付文档 | 1 个公共库，0 警告，0 错误 |

[浏览器脚本](../tool/check_web.cjs)在每次运行中通过 Chromium 协议模拟 10 次拼音组合和中文提交，前九次取消，最后选择设计组并检查 p-04。每轮先等到实际编辑器获得焦点。启用无障碍后，检查已展开目录、当前已选人员、停用标记、同名候选的位置和禁用尾项不能提交，同时覆盖失败重命名的键盘重试、F2 直接编辑数字、右键菜单、命令面板、跨文件保存、分支重试和树首尾跳转。脚本在独立无头浏览器运行。

[方案对照](comparison.md)另外记录 Flutter Autocomplete、dropdown_search 8.1.0 和 TreeSliver 的三项测试。这些依赖没有进入核心库。

## 输入与交互回归

- **S03 微软拼音通过。** Windows Profile 下用系统按键操控微软拼音。[独立测试](../example/integration_test/ime_windows.dart)要求有效的原生组合范围、提交后的完整汉字、恰好一次非空查询、恰好一次选择设计组并关闭浮层。[最终 10 轮记录](benchmarks/rc3/pinyin-windows.json)使用简拼 zw，按方向键更换候选后按实际排序用数字键选「张伟」，再用 ↓ 和 Enter 选人。先前全拼和空格选字也完成过业务断言，测试结束时发现额外的无障碍句柄未及时释放。改由 Flutter 测试框架管理句柄后完整重跑通过。
- **S05 窗口边界。** 核心测试将选择器固定在四个角，弹层打开后输入文字，缩小视口并依次切换 1.5、2 和 1 倍像素比。核对搜索框、候选可点击范围、焦点与输入内容。Web 无障碍模式曾在候选列表由上方翻回下方时重排输入框，导致浏览器失焦。RC3 固定了读屏顺序，浏览器脚本在输入「张伟」后将视口高度从 900 调到 800 再恢复，检查浮层确实翻转、搜索仍有焦点、选人后写入 `p-04`。这些检查没有更改 Windows 显示缩放设置。
- **交互修复。** 确认输入后才触发表单校验，换记录不携带未提交文字。剪贴板读取在失焦后过期，单独的空格子可复制回填，Tab 在成功保存后移动。切换项目时清理菜单和确认框，保留其他页面。更新命令权限与排序时使用命令 ID 恢复高亮。
- **布局和数据隔离。** 对相同 ID 的目录移除再插入、过期请求、面板切换后的键盘焦点、分栏受限时的首选比例和本地化动作均有回归用例。RC3 新增的 10 项测试覆盖输入法连续性、快速键盘移动、停用尾项、加载与重试、受控展开和焦点移出。它们已计入核心库的 76 项。

## 性能与回收

Windows Profile 采用 Flutter 3.44.9，本地数据和程序化操作。测量窗口约 1265 × 803，树视口高 338。每个数字为该轮 p95，时间单位为毫秒。[运行步骤](../example/README.md)和原始记录可用于复测。

| 场景 | 第一轮 | 第二轮 | 第三轮 | 口径 |
| --- | ---: | ---: | ---: | --- |
| [万节点树构建](benchmarks/rc3/rc-tree.json) | 0.554 | 0.486 | 0.592 | 预热后每轮 150 帧 |
| 万节点树光栅化 | 0.497 | 0.447 | 0.504 | 同一批 FrameTiming |
| [选择器打开](benchmarks/rc3/rc-select.json) | 7.421 | 7.313 | 7.660 | 1000 条本地数据最多返回 50 项，每轮 100 次，等待首项高亮与搜索框主焦点 |
| 方向键移动 | 6.095 | 6.055 | 6.020 | 每轮 100 次，等待下一项更新 |
| [Chrome 滚动](benchmarks/rc3/web-scroll-chrome.json) | 16.6 | 12.6 | 16.6 | Flutter 3.50.3，无头浏览器每轮 150 个 rAF 间隔 |
| [Edge 滚动](benchmarks/rc3/web-scroll-msedge.json) | 16.6 | 16.6 | 12.6 | 同上 |

[Chrome 有窗口呈现反馈](benchmarks/rc3/chrome-present.json)采用 Flutter 3.44.9 Web Release 和本地 CanvasKit。[脚本](../tool/check_presentation.cjs)在 1380 × 900 视口启用无障碍，每轮派发 300 次滚轮事件，记录万节点树首个可见文件的变化，并限定在页面开始和结束标记之间。三轮均移动了 300 行，分别取得 296、297 和 297 个相邻的 `Display::FrameDisplayed` 时间间隔。第一轮有 2 次反馈和其他帧时间戳相同，计算时合并同一时刻的反馈，保留所有长间隔。

Windows 上每轮的树构建和光栅化 p95 均低于 16.7 ms，选择器打开和移动 p95 分别低于 100 ms 和 50 ms。Chrome 呈现反馈的三轮 p95 分别为 **8.324、4.187、4.198 ms**，最长间隔分别为 8.367、8.371、8.350 ms。P01 按 Chrome 呈现反馈满足 p95 ≤ 20 ms。以上数据均未测显示器像素响应或物理输入延迟。

上表的无头浏览器结果来自构建结束后的单独复测，回调单次最长为 Chrome 29.1 ms 和 Edge 20.9 ms。另一次[并行构建期间的 Chrome 记录](benchmarks/rc3/chrome-concurrent-build.json)中，三轮回调间隔 p95 为 20.9、16.7、12.6 ms。浏览器回调受系统负载影响，P01 以有窗口的呈现反馈判定。

[分段搜索测试](../example/integration_test/search_latency.dart)直接设置输入框已提交的编辑值，使用 200 ms 防抖，模拟 80 ms 和 600 ms 两种服务。交替查询「张」和「张伟」，预热一组，每种延迟各取 20 个样本。每次只允许发出一次非空查询。按列独立计算 p95，单位为毫秒。[原始记录](benchmarks/rc3/search-windows.json)中的各阶段按微秒相加等于该次总耗时。

| 模拟延迟 | 提交到发起 | 模拟服务 | 响应至结果帧结束 | 总耗时 |
| --- | ---: | ---: | ---: | ---: |
| 80 ms | 202.358 | 81.866 | 6.593 | 288.963 |
| 600 ms | 202.603 | 602.027 | 6.413 | 809.739 |

这项测试不含输入法选字时间或真实网络请求。分段测试与微软拼音测试各自独立。Windows 的 `flutter drive` 输出了未检测到原生 integration_test 插件的提示。Dart 驱动完成了断言并写出报告。

[回收脚本](../example/integration_test/select_profile.dart)每批开关 100 次、展开时更换项目 30 次、移除宿主 30 次，跟踪控制器、焦点节点和选择器状态。累计跟踪 180 和 360 个对象。两批回收后均只有最后一次输入的 3 个对象仍可达，独立文本框接管并卸载后均为 0。此结论只涉及被跟踪对象。

## 交付与发布预检

1. 在根目录和 example 中分别运行 `flutter pub get`。格式检查用 Flutter 3.44.9 自带的 Dart。按[验收命令](acceptance.md)运行静态分析、组件和集成测试。仓库提供 Windows 双版本持续集成配置，本轮结果来自本机。
2. 用 Flutter 3.50.3 自带的 Dart 运行 `dart doc --output build/api`。实际发给试用者的 Windows 包需整体解压，保留 data 和 DLL。Web 包需由 HTTP 静态服务器提供。Windows 可执行文件未做代码签名。集成测试后，Flutter 3.50.3 的共享构建目录曾保留上次调试用的 `kernel_blob.bin`。示例的 Windows 安装规则会在 Profile 和 Release 排除调试内核和快照，持续集成也检查 Release 的 `app.so` 与调试文件。
3. 在仓库根目录运行 `dart tool/prepare_release.dart`。脚本在系统临时目录生成单独的候选目录，映射文档到 doc，省略本地缓存和构建产物，在候选目录执行 `flutter pub publish --dry-run`。输出首行给出目录。主工程保留 `publish_to: none`。脚本不会上传文件。
4. 根目录源码已按 MIT 授权，署名为 Workbench Kit contributors。示例字体的 [OFL](../example/assets/fonts/OFL.txt) 和 [Apache 2.0](../example/assets/fonts/roboto_license.txt) 随包保留。2026-12-15 加入[公开仓库地址](https://github.com/HunterWhiteMGXG/workbench_kit)后，Pub 预检为 0 条警告，退出码 0。命令只检查候选包，未上传到 pub.dev。

## X03 讲述人与无障碍验收

**本机验收通过。** 在 Windows 11 上用微软讲述人和 Flutter 3.50.3 的 Windows Release 示例核对语音，再通过 Windows 无障碍树检查焦点及文件 ID。这里只记录与示例相关的结果，临时录音已清理。复现步骤见[示例说明](../example/README.md)。

| 操作 | 实听与交互结果 |
| --- | --- |
| 组件预览 → 首次失败 | 进入编辑框时读出「搜索负责人、加载失败、重试」。Enter 后读出林静、产品组、已选中、第 1 项、共 9 项。Escape 返回原负责人按钮 |
| 组件预览 → 模拟延迟 | 600 毫秒请求先读「加载中」，再读已选人员。即使数据已到，语音也能完成加载提示。列表立即可操作，方向键会取消待播的旧结果 |
| 工作台 → 加载失败 | 收起和展开设计稿能读到对应状态。示例保留失败状态，重新展开后读出「设计稿、已展开、加载失败、重试」。Enter 后恢复文件列表 |
| 选择同名人员 | 研发组和设计组的张伟可区分。选择器用中文读出位置，向下越过第 5 项时听到「已跳过不可用选项，张伟，已停用」，随后是陈可、设计组、第 6 项、共 9 项 |
| 文件隔离与焦点 | 返回设计组确认，首页封面保存为 `p-04`。Shift+Tab 回树，启动图仍为 `p-02`，再回首页封面仍为 `p-04` |

复测中发现原生 Windows 的实时区域会漏读，显式通知又可能重复读出「警报」。RC3 让讲述人直接朗读有焦点的控件，保留原编辑器、输入光标和树行内容。Web 仍用实时区域。讲述人扫描模式可能接管方向键，实测用 Insert+3 将下一次按键传给应用。不同语速和读屏软件的具体断句可能不同。Chrome 和 Edge 的检查包括浏览器无障碍树及真实页面交互，语音实听限于原生 Windows 应用。

## 发布到 pub.dev 前的剩余事项

- **V01 独立接入。** 项目方确认暂时没有外部记录。三次空白工程自测不能代替两名未参与开发的 Flutter 开发者试用，留待[试用记录](trial.md)补齐。暂未声明其他操作系统、移动端或 WebAssembly 的支持。
- **发布权限**　未登录、未核验发布者身份或占用包名，未发布到 pub.dev。发布前应再次检查包名、账户、候选内容及上述人工结果。
