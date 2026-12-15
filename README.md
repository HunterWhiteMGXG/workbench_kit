# Workbench Kit · Flutter 生产力组件库

**0.2.0-rc.4 · 2026-12-15**　十个可独立接入的 Flutter 组件。核心包仅依赖 Flutter SDK。采用 [MIT 许可](LICENSE)，当前版本通过 GitHub 提供，尚未发布到 pub.dev。

[试用工作台](https://hunterwhitemgxg.github.io/workbench_kit/?page=workspace) · [试用多面板编辑器](https://hunterwhitemgxg.github.io/workbench_kit/?page=studio) · [组件预览](https://hunterwhitemgxg.github.io/workbench_kit/) · [API 文档](https://hunterwhitemgxg.github.io/workbench_kit/api/) · [下载 RC4](https://github.com/HunterWhiteMGXG/workbench_kit/releases/tag/v0.2.0-rc.4)

[RC4 验证与发布](docs/release.md) · [English quick start](docs/quick-start.en.md) · [接入与迁移](docs/components.md) · [测试和限制](docs/acceptance.md)

**[在线组件目录](https://hunterwhitemgxg.github.io/workbench_kit/)**　可直接试用下方 10 个组件。按 Ctrl+K 搜索中文名或 Dart 类名，调整属性并复制调用片段。右上角「综合示例」保留了工作台、多面板和异常恢复场景。

![数据表格的交互示例、属性和 Dart 调用片段](docs/images/component-lab.png)

| 组件 | 已实现的主要交互 |
| --- | --- |
| [WbSelect](docs/wb-select.md) | 搜索单选、输入法组合、异步去重、清除和重试 |
| [WbTree](docs/wb-tree.md) | 受控展开、懒加载、按需构建、方向键导航 |
| [WbContextMenu、WbCommandPalette](lib/src/commands/wb_commands.dart) | 嵌套菜单、局部快捷键、命令检索、分组、禁用原因和最近使用 |
| [WbSplitView](lib/src/layout/wb_split_view.dart) | 拖动分栏、键盘调整、最小尺寸、折叠与恢复 |
| [WbFileExplorer](lib/src/explorer/wb_file_explorer.dart) | 文件定位、重命名、确认删除和失败重试 |
| [WbDockLayout](lib/src/layout/wb_dock_layout.dart) | 同窗双组停靠、拖放和可序列化布局 |
| [WbForm](lib/src/forms/wb_form.dart) | 类型化字段、异步联动校验、脏状态、失败保留草稿 |
| [WbPropertyGrid](lib/src/forms/wb_property_grid.dart) | 属性分组、行内编辑、混合值提示和逐项还原 |
| [WbDataGrid](lib/src/grid/wb_data_grid.dart) | 数据适配器、鼠标和键盘选区、TSV 复制粘贴、批量校验与提交 |

RC4 增加了中英文组件目录、交互示例、API 说明和可复制的调用片段。数据表格支持鼠标拖选、自定义单元格、行号和行高。详见[变更记录](CHANGELOG.md)和[实测结果](docs/release.md)。

## 运行示例

已验证 Flutter 3.44.9 / Dart 3.12.2 和 Flutter 3.50.3 / Dart 3.14.3。进入示例后，最后一条命令也可以换成 `flutter run -d chrome`。

```sh
flutter pub get
cd example
flutter pub get
flutter run -d windows
```

**多面板**　点击右上角「综合示例」并选择「多面板」，或打开 `?page=studio`，右键重命名文件，拖动标签换栏，保存或恢复布局。在发布表单修改标题，再打开属性面板查看同一份草稿。尺寸表支持编辑和多行粘贴。「下次操作失败」可用于验证错误恢复。

![多面板编辑器](docs/images/studio.png)

**工作台**　选择「首页封面」，按 Ctrl+K 搜索「更换负责人」，或右键选择同名命令。搜索「张伟」并选中设计组成员。立即切到「启动图」再返回，确认前者为 `p-04`，后者保持 `p-02`。切换「保存失败」后再做一遍，可以验证回滚和重试。示例数据只保存在内存中，切换项目、模拟场景或重置会开启新会话。

![资源工作台](docs/images/workspace.png)

**树形视图**　查看选中和展开 ID，切换密度、模拟分支失败。选择「万级树」，聚焦树后用 End、Home 跳转到末尾和开头。Web 版支持 `?page=tree` 和 `?page=workspace` 直达页面。

**组件预览**　单独使用选择器，测试慢响应、失败重试、空结果、只读、禁用和密度。「代码」页会随配置更新。

![WbSelect 示例](docs/images/wb-select.png)

## 接入现有项目

在应用的 `pubspec.yaml` 中使用 Git 依赖，固定到已验证的 RC4 标签。

```yaml
dependencies:
  workbench_kit:
    git:
      url: https://github.com/HunterWhiteMGXG/workbench_kit.git
      ref: v0.2.0-rc.4
```

使用下载的源码时，也可以改用本地 path 依赖指向本仓库根目录。执行 `flutter pub get`，导入 `package:workbench_kit/workbench_kit.dart` 后即可使用，无需额外的全局初始化。在 StatefulWidget 的 State 中声明 `String? owner;`，再在有宽度约束的地方构建以下组件。

```dart
WbSelect<String, String>(
  label: '负责人',
  value: owner,
  idOf: (name) => name,
  labelOf: (name) => name,
  allowClear: true,
  loadOptions: (query) => const ['林静', '王川', '陈可']
      .where((name) => name.contains(query))
      .toList(),
  onChanged: (next) => setState(() => owner = next),
)
```

这里的三个名字互不重复。真实业务请用稳定的人员 ID。详情见 [WbSelect 使用指南](docs/wb-select.md) 和 [示例源码](example/lib/playground.dart)。

## 从这里开始

| 想做的决定 | 打开文档 | 重点 |
| --- | --- | --- |
| 第一版到底做什么 | [产品与交互规格](docs/product.md) | 用户、示例工作台、视觉、键盘、失败处理 |
| 怎么接入已有应用 | [架构与 API 草案](docs/api.md) | Dart 调用示例、状态归属、异步时序、SDK 兼容 |
| 开发计划和版本边界 | [开发计划与任务清单](docs/roadmap.md) | 首周逐日安排、8 周预算、10 个组件的拆分与依赖 |
| 怎么知道能交付了 | [验收与发布计划](docs/acceptance.md) | 回归用例、输入法实测、性能、试接入、版本准入 |

## 组件与应用的职责

[项目资源工作台](example/lib/workspace.dart)把选择器、树、命令和分栏接到同一个项目里，按文件和请求分别处理成功、失败和重试。[多面板编辑器](example/lib/studio.dart)提供文件操作、停靠、表单与表格的组合示例。首轮验收平台是 Windows 桌面和 Windows 上的 Chrome。

| 用户在做什么 | 预览版负责什么 | 应用自己负责什么 |
| --- | --- | --- |
| 找文件 | 树的展开、懒加载、键盘定位、行状态、失败重试 | 提供目录结构、决定可见资源 |
| 找负责人 | 组合输入、搜索防抖、忽略过期结果、焦点恢复 | 查询人员、提供稳定 ID 和显示名 |
| 变更负责人 | 选择器报告一次选择意图 | 按资源 ID 保存、报告失败、展示最终结果 |
| 换项目 | 清理浮层、焦点和待处理的旧请求 | 切换数据源、重置工作区状态 |

### 为什么先做这两个组件

搜索选择器能及早暴露输入法、异步请求和浮层问题。树控件能检验稳定 ID、长列表和焦点恢复。它们组合起来能验证从定位到修改再返回的完整操作。后面的命令面板复用搜索和浮层，资源浏览器复用树，属性编辑器复用选择器。

## 现有方案和需要验证的价值

| 已有方案 | 已经提供的能力 | 最先验证的问题 |
| --- | --- | --- |
| [Tide Kit](https://pub.dev/packages/tide_kit)、[desktop_ui_kit](https://pub.dev/packages/desktop_ui_kit) | 工作区、命令、面板或桌面控件 | 只想嵌入一棵树的团队，能否保留自己的路由和布局？ |
| [ui_core](https://pub.dev/packages/ui_core)、[dropdown_search](https://pub.dev/packages/dropdown_search) | 交互基础控件和可搜索选择器 | 既有方案加少量配置能否通过中文输入、乱序搜索和焦点测试？ |
| [TreeSliver](https://api.flutter.dev/flutter/widgets/TreeSliver-class.html)、[two_dimensional_scrollables](https://pub.dev/packages/two_dimensional_scrollables) | 按需构建树行和二维滚动 | 哪种实现能低成本支持受控展开、异步重试与焦点回退？ |
| [TrinaGrid](https://pub.dev/packages/trina_grid)、[fl_panel](https://pub.dev/packages/fl_panel) | 可编辑表格、可停靠布局 | 在主题、命令和焦点层适配，是否已经足够？ |

这些资料说明已有供给。**本项目的假设**是开发团队愿意采用一套有默认外观、能替换视觉、在真实键盘和中文输入法下有回归记录的组件。第 1 周做对照试验，第 8 周做独立接入验证。如果现有库通过用例且适配成本更低，就复用它，缩减自研范围。

## 原始开发顺序

1. **第 1 周**做最小对照样例，确认数据模型、键盘路径和宿主接入成本。
2. **第 2–4 周**完成选择器，先让一个只含人员搜索的页面可独立使用。
3. **第 5–6 周**完成树和指派流程，能重现并验证切换文件时的竞态。
4. **第 7–8 周**做双平台验收、文档、独立接入和预览候选包。
5. **0.2.0-dev.1** 已把右键菜单、命令面板、分栏接到工作台，并在多面板编辑器提供文件管理、停靠、表单、属性和表格。

以上是原始计划，开发版的实际验证范围见[验收记录](docs/acceptance.md)。
