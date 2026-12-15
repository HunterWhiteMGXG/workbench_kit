# WbTree 使用指南

[项目首页](../README.md) · [公开入口](../lib/workbench_kit.dart) · [树与工作台示例](../example/lib/workspace.dart) · [回归用例](../test/tree_test.dart)

`WbTree<T, K>` 在一个有高度边界的区域内展示可展开的目录和单选文件。树只需要 Flutter Widgets 上下文。每棵树占一个 Tab 停靠点，根节点深度为 0。

## 最小接入

把下面的组件放到现有页面中。直接使用业务对象，给每个节点分配全树唯一的稳定 ID。这里使用一个目录和两个文件，返回列表的顺序就是显示顺序。

```dart
import 'package:flutter/widgets.dart';
import 'package:workbench_kit/workbench_kit.dart';

typedef FileItem = ({String id, String name, bool folder});

class ProjectFiles extends StatefulWidget {
  const ProjectFiles({super.key});

  @override
  State<ProjectFiles> createState() => _ProjectFilesState();
}

class _ProjectFilesState extends State<ProjectFiles> {
  String? selected;
  Set<String> expanded = const {'art'};

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 320,
    child: WbTree<FileItem, String>(
      label: '项目资源',
      roots: const [(id: 'art', name: '设计稿', folder: true)],
      idOf: (item) => item.id,
      labelOf: (item) => item.name,
      hasChildren: (item) => item.folder,
      loadChildren: (folder) async => const [
        (id: 'cover', name: '首页封面', folder: false),
        (id: 'splash', name: '启动图', folder: false),
      ],
      selectedId: selected,
      expandedIds: expanded,
      onSelected: (id) => setState(() => selected = id),
      onExpandedChanged: (ids) => setState(() => expanded = ids),
      onLoadError: (id, error, stack) => debugPrint('目录 $id 加载失败，$error'),
    ),
  );
}
```

## 数据、缓存与错误

- 应用拥有 `selectedId` 和 `expandedIds`。只有确认另一个叶节点才触发 `onSelected`。展开回调给出新的不可修改集合，宿主在下一次构建传回后生效。外部更新请传新列表或集合。
- `hasChildren` 表示节点是目录。只有进入可见层级的展开目录才请求子项，包括预展开目录。每次返回该层完整列表，允许同步或异步。空列表显示「空目录」。
- 同一目录同时只有一个请求。收起会保留当前选中项、后代展开记录和加载结果。原请求可以完成并写入缓存。隐藏的目录不会被自动打开。
- 加载抛错时只在该目录下展示「加载失败 · 重试」。点击提示或在目录上按 Enter 重试，按左键仍可收起。需要区分失败和空目录时请抛出异常，避免用空数组代替异常。
- 重复 ID 和指向祖先的循环会使整批子项失效。通过 `onLoadError(id, error, stack)` 获取诊断。根数据无效时 `id` 为 null，整个树显示「树数据无效」。同名节点可以并存，业务应在标签里提供足够的上下文。
- 更新根列表会移除已删除分支的缓存，并忽略其旧响应。相同 ID 的保留目录复用缓存。项目切换或子节点数据需要刷新时，给树设置 `key: ValueKey((projectId, revision))`。宿主负责清除已删除文件的选择。失效的响应会被忽略，网络取消由宿主负责。

## 键盘和指针

可用 `onActiveChanged` 跟踪键盘活动行。传入 `onContextMenu(item, position)` 后，可在目标行的全局坐标显示操作菜单。若需要重命名、确认删除和失败重试，见 [WbFileExplorer](components.md)。

| 操作 | 结果 |
| --- | --- |
| Tab / Shift+Tab | 进入或离开。优先最近可见活动行，再找选中项或可见祖先，最后回到首行 |
| Page Up / Page Down | 按可见视口移动，保留一行重叠，移动不会选中文件 |
| ↑ / ↓、Home / End | 移动到相邻可见行或首尾。状态提示不参与导航，移动不会改变选中项 |
| → | 展开目录，已经展开时进入第一个可用子项 |
| ← | 收起目录，叶节点或已收起目录返回父级 |
| Enter / 空格 | 确认叶节点或切换目录。展开失败的目录会重试 |
| 点击 | 文件行选中，目录行切换，错误提示行重试 |

## 外观和边界

`WbTheme` 统一颜色、字号、圆角和间距。局部用 `density` 选择 30 或 38 逻辑像素的最小行高，放大字体时行高随文字增长。用 `strings` 或 `WbStrings.chinese.copyWith(emptyTree: '暂无资源')` 覆盖提示。可选的 `focusNode` 由传入方释放。

`nodeBuilder(context, item, state)` 仅替换标签区，可以绘制图标、计数和说明。状态包括 `selected`、`active`、`enabled`、`depth`、`hasChildren`、`expanded`、`isLoading`、`hasError`。缩进、箭头、选中标记、焦点和点击由外层绘制与处理，读屏名称来自 `labelOf`。自定义行内容应适配单行高度，避免嵌入可聚焦按钮或输入框。

当前版本实现单选、纵向滚动和按目录加载。节点数据缓存在内存里。结构变化时迭代生成可见索引，移动焦点和滚动复用索引。只有视口及缓存范围内的行会创建控件。暂未提供目录分页、级联多选、拖动、远程定位或单分支刷新。

## 实现选择

在本机 Flutter 3.44.9 上检查了 SDK 的 `TreeSliverNode`。构造时如果子列表为空，`expanded: true` 会被归为折叠，和「先展开，再等待异步响应」的受控状态有差异。本版使用 [TreeIndex](../lib/src/tree/tree_index.dart) 和定高的 `ListView.builder`，把展开集合、可见顺序和请求状态分开。代价是组件需自己维护可见祖先与滚动定位。当前没有引入第三方树组件，也没有对不同方案做性能排名。
