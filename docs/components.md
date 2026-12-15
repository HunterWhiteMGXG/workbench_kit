# 工作区组件接入与迁移

[首页](../README.md) · [中文选择器示例](wb-select.md) · [中文树示例](wb-tree.md) · [English](quick-start.en.md) · [实测记录](acceptance.md)

统一从 `package:workbench_kit/workbench_kit.dart` 导入。宿主提供文字方向、MediaQuery 和本地化环境。菜单、命令面板与文件确认框还需要 Navigator，选择器需要 Overlay。示例依赖 Material，核心包使用 Flutter Widgets 和 Services。

## 0.2.0-rc.4 迁移

[数据表格](#数据表格)增加鼠标拖选和一组可选参数。保留原有构造方式即可沿用默认布局。在[组件目录](https://hunterwhitemgxg.github.io/workbench_kit/)中按 Ctrl+K 搜索组件，切换到「API 文档」查看参数。原有示例可以从右上角「综合示例」或原链接打开。

## 0.2.0-rc.3 迁移

构造参数保持兼容。自定义语言可以覆盖 `WbStrings.expanded`、`collapsed` 和 `skippedUnavailable`。通过 `optionPosition: (index, total) => '第$index项，共$total项'` 设置候选位置的读法。下标从 1 开始，总数包含禁用项。自定义树行可读 `WbTreeNodeState.isEmpty` 判断目录成功加载后是否为空。

原生 Windows 通过更新焦点控件的语义名称朗读状态。接入方应提供能区分同名数据的 `labelOf`，例如姓名和部门。读屏测试可通过控件、稳定的业务键或名称片段定位对象，避免依赖语义节点编号。编辑器和自定义行内容在语义更新期间保留。Web 继续使用实时区域。

## 0.2.0-rc.2 迁移

保留原有构造方法。自定义语言可通过 `WbStrings.copyWith` 设置 `selected`、`unavailable` 和 `movePanel`。输入法组合中的文字暂存于编辑器，提交后才进入表单和命令过滤。换用其他表单控制器时丢弃未上屏文字。命令和菜单随作用域更新，宿主移除会关闭属于它的弹窗。

## 0.2.0-rc.1 迁移

原有构造方法兼容。示例和测试使用 `material_ui`，核心控件仍只依赖 Flutter。组件调用方沿用现有的应用壳。导入材料组件时，避免在同一文件混用两个 Material 入口。

- `WbSelectController.isOpen` 可读当前展开状态，`close()` 关闭浮层并使在途查询失效。挂载到其他实例前先卸载旧选择器。
- 在选择器、树、菜单、命令面板、表格中按 Page Up / Page Down 翻页。菜单支持 Home / End，退出子菜单时保留上一级的位置。命令面板保留搜索框的行首、行尾快捷键。
- 水平分栏遵循文字方向，键盘和指针始终向屏幕上的操作方向移动。停靠恢复会移除失效 ID。选中折叠区域的面板会将其展开。
- 文件管理器的 `validateName: (item, name) => name.contains('/') ? '名称不能含斜线' : null` 可在保存前返回错误。确认时组件会按 ID 重取对象并复核权限。宿主负责在存储层校验写入和处理并发修改。
- `form.changes` 返回相对已保存基准的字段差异。用 `form.replaceBaseline(record)` 载入完整业务记录，字段缺失、多余或类型不匹配会抛出 ArgumentError 并保留草稿。提交期间或销毁后返回 false。成功会清除当前草稿和旧校验，宿主应先决定如何处理未保存修改。
- 属性面板可传 `query` 和 `changedOnly`。查询匹配字段 ID、标题和组名，退出搜索后恢复原来的折叠状态。折叠组会显示首个错误。

## 从 0.1.0-dev.2 接入

原有 `WbSelect` 和 `WbTree` 的必填参数保持不变。新加的命令、编辑、布局能力均可按需使用。升级后在应用里重新执行 `flutter pub get`。每个控制器只绑定一个选择器。控制器在选择器卸载时自动断开，调用 `open()` 不改变已选值。树的 `onContextMenu(item, position)` 回传行对象和全局坐标，是否同时选中由宿主决定。

## 命令、菜单和快捷键

下面的组件可放入现有页面。焦点在按钮时按 Shift+F10，或者直接右键打开菜单。按 Ctrl+K 搜索同一条命令。

```dart
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:workbench_kit/workbench_kit.dart';

Widget tools(VoidCallback save, bool Function() busy) => WbCommandScope(
  commands: [
    WbCommand(
      id: 'save',
      label: '保存文件',
      group: '文件',
      shortcut: const SingleActivator(LogicalKeyboardKey.keyS, control: true),
      shortcutLabel: 'Ctrl+S',
      disabledReason: () => busy() ? '正在保存' : null,
      run: save,
    ),
  ],
  child: const WbContextMenu(
    items: [
      WbMenuItem.submenu('文件', [WbMenuItem.command('save')]),
    ],
    child: WbCommandPalette(label: '搜索命令'),
  ),
);
```

- 命令 ID 在一个作用域内唯一。嵌套作用域中同 ID 的本地命令优先。用 `visible` 控制可见性，用 `disabledReason` 返回禁用原因。执行入口再次检查可见性、禁用条件和在途状态。
- `WbCommandScope.of(context).execute(id)` 返回是否执行成功。异步命令应返回工作本身的 Future，避免操作进行中被重复触发。用 `onError` 记录执行异常。
- 菜单用 ↑ ↓ 移动，→ 进入子菜单，← 或 Escape 逐层返回。Enter 确认，点击空白区域退出。命令面板匹配标签、分组、ID 和关键词，空查询优先显示当前作用域最近六个成功命令。局部快捷键跳过文本输入框。
- `WbCommandPalette.show(context)` 和 `WbContextMenu.show(context, position: point, items: items)` 需要作用域内部的 context。网页示例由宿主关闭浏览器默认右键菜单，核心不会修改整个页面的默认行为。

## 布局和文件管理

| 控件 | 接入方式 | 边界和交互 |
| --- | --- | --- |
| `WbSplitView` | 传 `first`、`second`、`ratio` 和 `onChanged`，在有宽高约束的容器内使用。使用 `collapsed` 与 `onCollapsedChanged` 允许折叠 | 拖动分隔条或聚焦后按方向键。Home、End 到约束边界，双击或 Enter 折叠，点击或 Enter 恢复。空间不足时按双方最小尺寸比例分配，不覆盖原比例 |
| `WbDockLayout` | 每个 `WbDockPanel` 有稳定的 id、label 和 child。宿主传入 `layout` 并在 `onChanged` 回填。窄屏可以切换为 `Axis.vertical` | 拖动标签到目标栏或目标标签前，落点有高亮。也可以点栏末的方向按钮。移动和切换标签保留子组件状态。当前支持同一窗口的两组面板 |
| `WbFileExplorer<T,K>` | 复用 WbTree 数据参数，额外提供 `lookup` 按 ID 查询最新对象。通过 `canModify` 限制写入。传入 `onRename`、`onDelete` 和可选 `errorLabel` | F2 重命名，Delete 打开确认框，Escape 取消。失败时保留输入和原列表。宿主应在服务成功后更新模型，抛错时不提前修改。成功后重建树缓存。真实文件读写、冲突检查、权限和已删除节点的选择清理由宿主负责 |

布局保存示例使用 `jsonEncode(layout.toJson())`。还原时调用 `WbDockState.restore(jsonDecode(saved) as Map<String, Object?>, currentIds)`。格式版本为 1，包含两组 ID、活动标签、分栏比例和折叠状态。已移除或重复的面板会被过滤，新增面板补在第二组，未知版本回到默认布局。保存位置由应用决定。示例仅在当前会话保留。参见[工作台](../example/lib/workspace.dart)和[多面板编辑器](../example/lib/studio.dart)。

## 表单与属性

为每个独立草稿创建一次字段和 `WbFormController`，在宿主 dispose 时释放控制器。下面是一个必填标题和依赖公开开关的路径。

```dart
import 'package:workbench_kit/workbench_kit.dart';

class Draft {
  final published = const WbField(id: 'published', initialValue: true);
  late final slug = WbField<String>(
    id: 'slug',
    initialValue: '',
    validate: (value, values) async {
      if (!values.read(published)) return null;
      return value.isEmpty ? '请填写公开路径' : null;
    },
  );
  late final form = WbFormController([published, slug]);
}
```

`WbForm(controller: draft.form, builder: (context, form) => ...)` 订阅状态。字符串使用 `WbFormTextField`，其余控件用 `form.read(field)` 和 `form.set(field, value)`。字段与 ID 需要在控制器生命周期内保持稳定。验证器可读同一份快照中的其他值。默认 180 ms 防抖后验证全部字段，旧结果失效。

调用 `await form.submit((values) => repository.save(values.toMap()))`。提交期间锁定编辑，重复请求返回 false。验证失败从 `form.error(field)` 读提示，提交失败从 `form.failure` 读取异常。仅成功后更新基准。用 `form.reset(field)` 还原一项，用 `form.reset()` 恢复最近成功快照。

`WbPropertyGrid` 与表单可以使用相同的控制器。每行 `WbProperty<T>` 提供字段、分组、标题和接收 value 与 set 的编辑器。设置 `mixed: true` 可以展示多个值。应用负责确定真实混合状态并处理多个对象的写入。示例中的浅色、深色版本可以一起切换导出格式。

[深色属性面板截图](images/studio-dark.png)展示了多值状态和单项还原。切换到同组的「尺寸表」即可试用表格。

## 数据表格

按住鼠标主键拖动可选择矩形区域。用 `showRowNumbers` 显示行号，用 `rowHeight` 和 `headerHeight` 设置首选高度。大字号下行高会增加。通过 `WbGridColumn.cellBuilder` 包裹单元格文字，可以添加缩略图。编辑、读屏和剪贴板仍使用适配器的文本。

`initialSelection` 只在组件挂载时生效。坐标从零开始，行号栏不计入列索引。若任一端越界则使用首格。用 `onSelectionChanged` 获取后续选区，`WbGridSelection.cellCount` 返回矩形内的单元格数。

派生 `WbGridAdapter`，提供 `rowCount`、`columns`、`valueAt` 和 `commit`，按需重写 `validate`。使用 `WbDataGrid(label: '尺寸表', adapter: adapter)`。表格需有宽高约束，数据集更换或排序后用新的 Key 重置坐标。后端写入前将行坐标映射到稳定业务 ID。示例的 `_Sizes` 在等待保存前捕获目标对象。

| 操作 | 效果 |
| --- | --- |
| 单击、方向键、Home / End | 移动活动单元格。Ctrl 或 Command 加 Home / End 跳转到首尾 |
| Shift 加方向键或点击、Ctrl / Command+A | 扩展矩形选区或全选 |
| Ctrl / Command+C、V | 通过系统剪贴板复制和粘贴制表符分隔的纯文本 |
| 双击、F2、Enter | 开始编辑。Enter 提交，Escape 放弃草稿。Tab 或 Shift+Tab 在成功后按行前进或后退一格，在首尾离开表格 |

单独复制空单元格会写入 `""`，从空剪贴板粘贴则保持原值。失去焦点后，尚未返回的剪贴板读取失效。只读列或越界会拒绝整批粘贴。校验失败会保留草稿、标记错误并定位第一处错误。修正后整批提交，失败可以重试。适配器需保证整批成功或抛出异常且不部分写入。复制时用双引号保护制表符、引号与换行，粘贴会解析带引号的 TSV、双写引号、CRLF 和末尾空单元格。未闭合引号会拒绝整批写入。修正出错的单元格时，第一次 Escape 取消当前编辑，第二次取消未提交的批次。按需构建行，列在每行内完整构建，适合纵向长表。暂不提供公式、透视、冻结数据列和跨窗口操作。
