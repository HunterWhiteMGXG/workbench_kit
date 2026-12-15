# 架构与 API 草案

[首页](../README.md) · [产品规格](product.md) · [任务排期](roadmap.md) · [验收](acceptance.md)

0.2.0-dev.1 的十个组件共用同一 Flutter package、主题和本地化文案。接入时请先看 [WbSelect](wb-select.md)、[WbTree](wb-tree.md) 和[其余八个组件的用法与迁移](components.md)。业务模拟与保存逻辑保留在[工作台](../example/lib/workspace.dart)和[多面板编辑器](../example/lib/studio.dart)。下文保留第一轮 API 设计和选型依据，实际导出以[公共入口](../lib/workbench_kit.dart)为准。

## 1. 接入时需要的代码

包名暂定 `workbench_kit`。首版只提供一个公共入口 `package:workbench_kit/workbench_kit.dart`，使用其中一个组件无需初始化工作区、安装路由、注册全局服务或选择指定的状态管理库。

### 将负责人选择器放进已有详情页

示例中的 `Person` 是宿主自己的人员对象，`search` 接收已提交的搜索词。组件允许同步返回本地结果或异步返回远程结果。

```dart
Widget ownerField({
  required String fileId,
  required Person? owner,
  required bool saving,
  required Future<List<Person>> Function(String) search,
  required void Function(String, Person?) assign,
}) {
  return WbSelect<Person, String>(
    key: ValueKey(fileId),
    label: '负责人',
    value: owner,
    idOf: (person) => person.id,
    labelOf: (person) => '${person.name} · ${person.team}',
    isOptionEnabled: (person) => person.active,
    loadOptions: search,
    readOnly: saving,
    allowClear: true,
    onChanged: (person) => assign(fileId, person),
  );
}
```

这里的 `fileId` 是构建时的值。切换文件会更换字段的 Key 并销毁旧搜索会话。保存操作捕获发起时的 ID，异步完成时仍写入这条记录。

### 将目录树放进任意侧栏

```dart
Widget resourceTree({
  required String projectId,
  required List<Resource> roots,
  required Future<List<Resource>> Function(Resource) children,
  required String? selectedId,
  required Set<String> expandedIds,
  required ValueChanged<String> select,
  required ValueChanged<Set<String>> expand,
}) {
  return WbTree<Resource, String>(
    key: ValueKey(projectId),
    label: '项目资源',
    roots: roots,
    idOf: (item) => item.id,
    labelOf: (item) => item.name,
    hasChildren: (item) => item.isFolder,
    loadChildren: children,
    selectedId: selectedId,
    expandedIds: expandedIds,
    onSelected: select,
    onExpandedChanged: expand,
  );
}
```

调用方将 `selectedId` 和 `expandedIds` 写回自己的状态，并在下一次构建传回。树需要有高度边界，例如放在 `Expanded` 里。目录是否可展开独立于子节点是否已加载。

## 2. 公共契约

两个组件都使用 `T extends Object` 代表数据对象，`K extends Object` 代表稳定 ID。ID 在同一数据源内唯一，树要求全树唯一。禁止用数组下标或显示名充当 ID。默认比较依据是 ID 的相等性，刷新时创建新对象不会丢失选择。

| 字段或回调 | 类型或默认值 | 规则 |
| --- | --- | --- |
| `label`、`idOf`、`labelOf` | `String`、`K Function(T)`、`String Function(T)` | 必填。自定义内容仍保留可读标签 |
| `focusNode` | `FocusNode?` | 可选，传入节点由宿主释放。组件自建节点不得在每次 build 重新创建 |
| `enabled` | 默认 true | false 时停止交互、退出焦点遍历并关闭已开的浮层 |
| `WbSelect.value` | `T?` | 必填，null 表示无值。已选项不需要出现在当前搜索页 |
| `loadOptions` | `FutureOr<List<T>> Function(String)` | 必填。空串加载建议。回调自行匹配，组件不做第二次文本过滤。示例服务最多返回 50 项 |
| `onChanged` | `ValueChanged<T?>` | 必填。只报告新的选择或清除。相同 ID、关闭、外部回填、刷新都不重复通知 |
| `isOptionEnabled`、`allowClear`、`readOnly` | 默认全部可选、false、false | 只读入口仍可聚焦，忙碌时不允许打开和清除。禁用候选不能被键盘或鼠标确认 |
| `debounce` | 默认 200 ms | 仅延迟已提交的非空搜索词。允许设为零。打开、清空搜索词和重试立即请求 |
| `WbTree.roots`、`hasChildren` | `List<T>`、`bool Function(T)` | 由宿主提供有序根节点，true 表示目录，包括目前没有子项的目录 |
| `loadChildren` | `FutureOr<List<T>> Function(T)` | 按目录懒加载，首版一次取完该层。成功后按目录缓存，失败允许局部重试 |
| `WbTree.onLoadError` | `void Function(K?, Object, StackTrace)?` | 回传失败目录 ID 和诊断，根数据校验失败时 ID 为 null |
| `selectedId`、`onSelected` | `K?`、`ValueChanged<K>` | 仅叶节点可被确认。已选项再次确认时不重复通知。宿主可以主动置空 |
| `expandedIds`、`onExpandedChanged` | `Set<K>`、`ValueChanged<Set<K>>` | 每次返回新的不可变集合，不修改宿主传入值。宿主回填后才更新可见树 |
| `optionBuilder`、`nodeBuilder` | 可选内容构建器 | 只替换行内容，焦点、点击、布局和语义由组件持有。状态快照包含活动、选中、可用、深度或展开信息 |

**最小主题接口**　`WbTheme` 传递不可变的 `WbThemeData`，含颜色、文字样式、尺寸、密度、圆角、动效。通过 `copyWith` 局部替换。没有主题包装时使用默认亮暗值。中英文默认文案根据宿主 Locale 解析，缺失语言回退英语。提供局部文案覆盖，禁止依赖全局单例。

**状态边界**　首版只提供受控选择和受控展开。宿主拥有业务值与持久化，组件拥有短暂交互状态。需要命令式打开、滚到指定行或刷新分支时，先验证两个真实场景，再考虑公共 controller。避免同一状态同时被 value、initialValue 和 controller 控制。

## 3. 整体组织

单包内的 `src` 不作为稳定 API，示例只从公开入口导入。

```text
lib/
  workbench_kit.dart          公共导出清单
  src/
    foundation/               搜索请求代次
    interaction/              输入法组合状态、浮层定位
    theme/                    视觉变量、密度、局部覆盖
    l10n/                     默认文案与覆盖
    select/                   查询状态、入口、候选列表
    tree/                     节点索引、可见行、分支加载、树视图
example/
  lib/                        独立示例、资源工作台、模拟数据
  integration_test/           宿主导航与组合场景
test/                         纯逻辑、Widget、语义、视觉回归
docs/                         规格、任务与验证记录
```

- 纯 Dart 逻辑不持有 BuildContext。测试用可控的时钟和 `Completer` 触发乱序响应。
- Flutter 交互层以 `Focus`、`Shortcuts`、`Actions`、`Semantics` 和 `OverlayPortal` 为候选。键盘处理只在局部生效，单个按键只有一个提交入口。参考 [Flutter 焦点系统](https://docs.flutter.dev/ui/interactivity/focus)。
- 两个组件互不导入。从第二个使用场景中提取共享逻辑。首版不绑定 Riverpod、Bloc、GetX、HTTP 客户端、文件系统或路由。
- 宿主需提供文字方向、文字样式与 MediaQuery。选择器还需要 Overlay。资源树需有高度约束，可放入 SizedBox 或 Expanded。
- 默认外观可以替换。手势、命中范围和语义留在外层，首版内容构建器不支持在行内嵌入第二套焦点系统。

## 4. 容易出错的状态变化

### 搜索结果必须属于当前会话

1. 打开时生成会话编号并查询空串。入口显示的值和搜索框内容分别维护。
2. 每次文字变化立即让旧请求失效，停止旧计时器。输入法处于有效、未折叠的 composing 范围时，不改文字、不启动新请求、不提交选择。清除旧候选的可提交状态。参见 [Flutter TextInputFormatter](https://api.flutter.dev/flutter/services/TextInputFormatter-class.html)。
3. 输入提交后按最终文本去重。创建新查询代次，再等待防抖。相同文本在先前请求失效或失败后仍可重新查询。
4. 仅当组件仍挂载、浮层打开、会话和查询代次都匹配，才写回成功或错误。旧请求的 finally 也不能关闭新请求的加载态。忽略过期结果并不意味着底层网络已取消。
5. 关闭、禁用、切换资源或销毁时令会话失效，撤销计时器，释放内部节点和监听。由 Escape 或确认关闭时恢复入口焦点，外部点击和 Tab 不得抢回焦点。

选词和选择不能仅靠读取一次 composing 判断。优先使用文本系统的提交语义，记录真实输入法按键和编辑回调的先后顺序，只记录事件类别和序号。若平台不能区分确认选词和提交选择，先改为显式移动到候选后确认，并保留底层复现。

### 树的四种状态彼此独立

| 状态 | 拥有者 | 关键规则 |
| --- | --- | --- |
| 当前选中 ID | 宿主 | 目录收起不清除详情，真实删除由宿主清理 |
| 展开 ID 集合 | 宿主 | 允许多个分支并存。折叠父级可保留后代的展开记忆 |
| 活动行和可见顺序 | 树 | 保留单一键盘焦点。扁平的可见 ID 列表支持方向键、首尾和滚动定位。被折叠时回到可见祖先 |
| 子节点缓存 | 树 | 每个分支独立维护未加载、加载中、已加载、空、失败及请求代次。不同分支互不阻塞 |

同一目录的重复展开共享在途请求。收起时不强制取消，允许当前数据源下的结果进入缓存，不能重新展开目录或移动焦点。预展开的可见目录首次进入视图时也要加载。失败重试只增加对应目录的代次。

根数据变动时清理已移除分支、悬空活动行和过期请求。相同 ID 的外部数据若已换代，预览版由宿主更换包含数据版本的 Key 清空缓存，并按需保留受控选择。循环引用、重复 ID 在调试期报错，运行时隔离异常分支并提供可诊断信息，不能无限递归。

### 保存由示例应用处理

以 `fileId` 为键维护最近一次成功的负责人、待保存值、请求编号和错误信息。对同一文件在途时锁定编辑，其他文件仍可使用。返回成功只写入匹配文件与请求的记录，失败还原上次成功值并显示「重试」。项目切换后旧项目的响应全部失效。选择器没有保存服务的概念。

## 5. 优先验证哪种实现

| 选择 | 首选实验 | 需要切换方案的信号 |
| --- | --- | --- |
| 搜索 | 用 [RawAutocomplete](https://api.flutter.dev/flutter/widgets/RawAutocomplete-class.html) 和一个现有选择器跑相同用例 | 原生候选为空时会关闭列表。若加载、空态、错误重试需要伪造候选，评估独立输入与浮层 |
| 树 | 用 [TreeSliver](https://api.flutter.dev/flutter/widgets/TreeSliver-class.html) 验证按需构建与受控展开 | 若展开状态难以同步或虚拟行焦点丢失，改用可见 ID 列表加惰性 Sliver。双向滚动另评估 [TreeView](https://pub.dev/packages/two_dimensional_scrollables) |
| 浮层 | [OverlayPortal](https://api.flutter.dev/flutter/widgets/OverlayPortal-class.html) 配合边界检测 | 入口离屏后浮层语义可能丢失。必须覆盖离屏、窗口缩放、嵌套导航、滚动和销毁测试 |
| 搜索输入 | 优先复用 SDK 文本编辑和现有可访问控件 | 自组 EditableText 若损失剪贴板、输入法或读屏行为，先换成熟输入实现，再调整依赖策略 |
| 表格与停靠 | 在后续独立做现有库适配试验 | 只有真实需求无法覆盖且成本可承受时，才讨论自建引擎 |

选型记录需包含同一用例的结果、依赖、许可、维护成本、版本范围与放弃原因。所有第三方类型留在适配层，避免成为公开类型的一部分。

## 6. SDK 与发布策略

工作区检查得到 Flutter 3.44.9 stable 和 Dart 3.12.2。先以此作为本地测试点，并在独立环境中增加 Flutter 3.50.x 和发布时的稳定版，重复的版本合并。只对实际通过的版本和平台声明支持。

[Flutter 官方迁移说明](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)记载了 3.47 发布独立设计包，3.50 弃用 SDK 内旧导入的变化。核心优先依赖 `flutter/widgets.dart`、`flutter/services.dart` 等公共接口。宿主示例分别验证旧版集成和新版独立设计包，避免在同一文件根据 SDK 版本切换不存在的 import。

- 优先使用同一份公共源码。需要两种宿主时，另用最小宿主工程做兼容测试，示例不绑死核心下限。
- 若依赖实际要求更高 SDK，先比较换实现、移出适配层、提高最低版本的成本。锁定结论后再填写 pubspec 约束，保留验证记录。
- 不在这次规划中升级本机 SDK。没有实测的 macOS、Linux、移动端和 WebAssembly 构建单独列为待验证。
