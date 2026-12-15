# Workbench Kit 示例

在本目录运行 `flutter pub get` 和 `flutter run -d windows`，或使用 `flutter run -d chrome`。项目、文件和保存状态仅保存在内存中。

## 组件目录

[组件目录](lib/lab.dart)默认打开数据表格。按 Ctrl+K 或点击搜索框，输入「分栏」或 `WbSplitView` 即可跳转。浏览器可通过 `?component=WbDataGrid` 这样的地址直达任意组件。窄屏使用左上角菜单，属性和代码位于示例下方。

- 选择组件后，在「交互示例」中操作实际控件。切换到「API 文档」再返回会保留当前示例。重置或切换组件会重新初始化示例数据。
- 调整属性后，右侧显示对应的 Dart 调用片段。复制到项目时需提供自己的数据模型、控制器和回调。表格适配器和缩略图示例见 [asset_grid.dart](lib/asset_grid.dart)，其余示例见 [samples.dart](lib/samples.dart)。
- 数据表格中拖动选择多个单元格，双击宽度或高度可输入 1 至 16384 的整数。按 Enter 保存，按 Esc 放弃。文件名与 ID 只读。

## 综合示例

点击右上角「综合示例」进入原有测试场景，点左上角返回组件目录。Web 版可用 `?page=playground`、`?page=tree` 和 `?page=design` 直达选择器、树和设计系统。

- [交互页面](lib/playground.dart)包含本地检索、延迟、首次失败和无结果四种场景。
- [模拟人员](lib/members.dart)包含两位同名可选人员和一位停用人员。
- [树和工作台](lib/workspace.dart)展示受控展开、缓存、独立保存和重试。窄屏选择文件后进入详情，点「返回资源」恢复树的位置。可通过「查看当前文件」进入已选项。
- [模拟数据](lib/resources.dart)支持正常、搜索乱序、目录首次加载失败、首次保存失败和一万节点。切换场景或项目会重置数据。搜索乱序模式下输入「张」，等待约 300 ms 再补「伟」。旧查询即使晚到也不能把「张宁」重新放进结果。
- 工作台按 Ctrl+K 搜索「更换负责人」，也可以右键文件或按 Shift+F10 调用菜单。Web 版可从 `?page=workspace` 进入。
- [多面板](lib/studio.dart)支持 F2 重命名、Delete 确认删除、拖动标签换栏、恢复布局、跨面板共享草稿和表格批量粘贴。Web 版可从 `?page=studio` 进入。
- `flutter test` 检查布局与导航。`flutter test integration_test -d windows` 在同一个 Windows 测试入口运行指派、多面板及万级树滚动检查。
- 构建本地提供 CanvasKit 的 Web 版本可用 `flutter build web --release --no-web-resources-cdn`。通过 HTTP 静态服务器打开 `build/web/`。

## 一万节点滚动测量

在本目录执行以下命令。Windows 下的 Profile 测试会预热并滚动三轮，每轮 150 次，每次向下移动一行。终端给出 Flutter 每帧构建和光栅化的 p95 与最大值。原始微秒样本写入 `build/integration_response_data.json`。

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/tree_scroll.dart --profile -d windows
```

详见[验收记录](../docs/acceptance.md)。该脚本只测 Flutter 的构建和光栅阶段，显示器呈现间隔和输入延迟需要另外采样。

## 可选的 Chrome 复测

从仓库根目录运行下面的静态服务器，另开终端在同一目录执行 Node 脚本。需要已安装的 Chrome、Node 和 Node 能解析的 `playwright` 包。该工具独立于 Flutter 包的依赖。使用上面构建的 Web Release，端口可以同时修改。

```sh
python -m http.server 63498 --bind 127.0.0.1 --directory example/build/web
```

```sh
node tool/check_web.cjs 63498
```

脚本在独立的无头浏览器中启用无障碍，逐一检查十个组件的示例和 API，核对安装版本、拖动选区、Ctrl+K 搜索，再验证重命名失败后键盘重试、F2 直接编辑尺寸、命令和指派、搜索浮层上下翻转后保留输入焦点、失败重试、树首尾跳转。滚动时的浏览器回调间隔写入 `.dart_tool/web-scroll-chrome.json`。在命令末尾追加 `msedge` 可改用 Edge。输入法环节使用浏览器协议合成组合输入。

要验证 Chrome 呈现反馈，在包根目录对同一个本地 Web 服务运行 `node tool/check_presentation.cjs 63498`。需要安装 Chrome 和 Playwright，保持浏览器窗口可见。脚本用独立浏览器记录三轮各 300 次滚轮操作，核对滚动进度与帧数，再将相邻呈现反馈间隔写入 `.dart_tool/chrome-present.json`。p95 超过 20 ms 或采样不足时退出失败。

## 选择器延迟和回收测量

在本目录运行以下命令，预热后测量三轮打开和方向键响应，并在两批销毁后通过测试进程的 VM Service 检查弱引用。每次驱动会重写 `build/integration_response_data.json`，对比前请分别保存。

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/select_profile.dart --profile -d windows
```

模拟搜索需要单独运行下面的驱动。它从设置输入框已提交值开始计时，交替执行 80 和 600 毫秒延迟的请求。预热后每档记录 20 次，分别计算发起前、模拟服务、响应到结果帧和总时长。

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/search_latency.dart --profile -d windows
```

## 微软拼音和讲述人人工复测

在 Windows 上打开微软拼音中文输入模式，再从本目录运行以下独立检查。每轮默认等待最多 90 秒，可用 `--dart-define=WB_IME_TIMEOUT=150` 调整。连续 10 轮输入 zhangwei 或简拼 zw，先在系统候选窗切换候选，再按实际排序用数字键或空格确认「张伟」，再按方向键 ↓ 和 Enter 选择设计组。脚本检查原生 composing 范围、检索次数及唯一的选中回调。此检查从常规 CI 分离，需操作系统候选窗口和真实按键。

```sh
flutter drive -d windows --driver=test_driver/integration_test.dart --target=integration_test/ime_windows.dart --profile
```

用微软讲述人复测时，先确认示例窗口在前台。测试用数据均来自本地示例。每步等待当前提示读完，核对[实测记录](../docs/release.md)。

1. 打开「综合示例」，在组件预览中选「首次失败」，打开负责人，确认读出加载失败和重试。回车后应听到林静、产品组、已选中。按 Escape 返回入口。
2. 改选「模拟延迟」，打开时核对加载中和结果。按下方向键时应立即跟随当前项。切换到「空结果」后打开，确认没有匹配项。
3. 在工作台聚焦「设计稿」，用左右键收起、展开，向下到已选中的首页封面。Tab、Enter 打开负责人。用下方向键区分研发组和设计组的张伟。再下移应跳过已停用的同名人员并到达陈可。向上回到设计组并确认。
4. Shift+Tab 返回树，切换到启动图再回首页封面，核对 p-04、p-02、p-04。切到「加载失败」场景，收起并再次展开设计稿，回车重试，再向下进入文件。

## 示例字体

示例的 Roboto Mono 取自 Flutter SDK 随附的 DevTools，附带 [Apache 2.0 许可](assets/fonts/roboto_license.txt)。TablerLab 只包含目录用到的 26 个 Tabler 图标，字形和代码点来自 flutter_tabler_icons 1.43.0，附带[许可](assets/fonts/tabler_license.txt)。示例使用本地生成的素材缩略图，核心包无需加载这些资源。

WorkbenchSC 是 Noto Sans SC 的示例字符子集，覆盖示例文案和常用测试词。其他输入可能触发系统或 Web 字体回退。原字体及子集遵循 [SIL OFL 1.1](assets/fonts/OFL.txt)，[许可来源](https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/OFL.txt)。Roboto 取自 Flutter SDK 的 material_fonts，附带 [Apache 2.0 许可](assets/fonts/roboto_license.txt)。这些字体只在示例中使用。
