# WbSelect · 搜索单选

[项目首页](../README.md) · [公共入口](../lib/workbench_kit.dart) · [示例数据](../example/lib/members.dart) · [组件测试](../test/select_test.dart)

## 从现有 Flutter 应用接入

本仓库是本地开发包。假如业务应用与本仓库同级且本仓库目录叫 `flutter`，在业务应用的 pubspec.yaml 的 `dependencies` 下添加以下依赖。按实际目录调整路径。

```yaml
dependencies:
  workbench_kit:
    path: ../flutter
```

在应用目录运行 `flutter pub get`。宿主应当提供 Overlay、MediaQuery、Directionality 和本地化上下文。使用 MaterialApp 或带导航器的 WidgetsApp 即可。在 Row 中使用时请用 Expanded 或 SizedBox 给选择器提供有限宽度。

```dart
import 'package:flutter/widgets.dart';
import 'package:workbench_kit/workbench_kit.dart';

typedef Person = ({int id, String name, String team, bool active});

class OwnerField extends StatefulWidget {
  const OwnerField({super.key, required this.search});

  final Future<List<Person>> Function(String) search;

  @override
  State<OwnerField> createState() => _OwnerFieldState();
}

class _OwnerFieldState extends State<OwnerField> {
  Person? _owner;

  @override
  Widget build(BuildContext context) {
    return WbSelect<Person, int>(
      label: '负责人',
      value: _owner,
      idOf: (person) => person.id,
      labelOf: (person) => '${person.name} · ${person.team}',
      loadOptions: widget.search,
      isOptionEnabled: (person) => person.active,
      allowClear: true,
      onChanged: (next) => setState(() => _owner = next),
    );
  }
}
```

## 数据和行为

- **选择状态**由宿主保管。`value` 可以为 null。清除会回调 null，取消、重复选择相同 ID、父组件重新传值不触发回调。服务端写入由应用处理。
- **查询**由 `loadOptions` 实现，可返回 List 或 Future。空串表示展示建议项，组件不会再次过滤。内容变化立即使旧查询作废，非空新查询默认等待 200 ms。把 `debounce` 设为 `Duration.zero` 可跳过等待。
- **异步边界**按请求代次判断。失效结果和错误不会改界面，底层网络并不会自动取消。数据源或业务对象发生切换时使用 `key: ValueKey(fileId)`。同一个查询内的 ID 必须唯一。重复 ID 会进入失败态。
- **失败与重试**时保留已选值和查询词。点击重试或按 Enter 可立即重发查询。`onLoadError` 可接收当前错误与堆栈，界面只显示本地化提示。
- **交互状态**通过 `enabled`、`readOnly`、`allowClear` 和 `isOptionEnabled` 设置。只读仍可聚焦，禁用会跳过焦点。传入的 `focusNode` 由调用方释放。
- **自定义外观**通过 `valueBuilder` 替换入口内容，`optionBuilder` 替换候选行。后者另接收 `WbOptionState`，包含 `highlighted`、`selected`、`enabled`。自定义内容只负责显示，交互和语义由组件管理。让 `labelOf` 返回能区分同名项的完整说明。

## 键盘

要从命令或菜单打开选择器，请给对应实例传入一个稳定的 `WbSelectController`，在命令回调调用 `controller.open()`。通过 `isOpen` 判断是否展开，`close()` 可取消本次选择并忽略旧请求。每个控制器只关联一个挂载中的组件。选中值仍由宿主通过 `value` 和 `onChanged` 管理。见[工作台](../example/lib/workspace.dart)。

| 键 | 关闭时 | 打开时 |
| --- | --- | --- |
| Enter | 展开 | 确认高亮项，失败时重试 |
| 空格 | 展开 | 在搜索框中输入空格 |
| Page Up / Page Down | 沿用宿主行为 | 按视口翻页，跳过禁用项 |
| ↑ / ↓ | ↓ 可展开 | 移动高亮，自动滚动并跳过禁用项 |
| Escape | 交给页面 | 取消并将焦点还给入口 |
| Tab / Shift+Tab | 常规遍历 | 关闭并从入口向后或向前遍历 |
| Delete | 允许清除时清空选择 | 由文本编辑器处理 |

输入法组字时暂停检索和候选确认。Web 还在搜索框聚焦期间监听浏览器组字开始、结束事件，补充部分引擎未传递的组字范围。关闭即解除监听。无需在宿主注册全局快捷键。

## 主题与文案

没有 WbTheme 时按 MediaQuery 的平台亮度选取默认主题。若应用有独立的亮暗开关，请在宿主显式提供主题。默认行高至少 38，紧凑模式至少 30，文字放大时行高也会增加。下例中的 `child` 是任意子树。

```dart
WbTheme(
  data: WbThemeData.dark.copyWith(
    density: WbDensity.compact,
    colors: WbColors.dark.copyWith(accent: const Color(0xFFA8C5FF)),
    radius: 8,
  ),
  child: child,
)
```

可通过 `WbTheme.of(context)` 获取最近的颜色、文字样式、间距单位、圆角和动效。组件的 `density` 优先于主题配置。宿主语言为中文时使用简体中文文案，其余语言默认英语。可按需传入 `strings: WbStrings.of(context).copyWith(empty: '未找到成员')`。业务字段名、候选文本和错误记录由宿主提供。

## 范围与选型

当前仅支持单选和单次结果集。滚动列表按需构建可见行。分页、多选和系统原生弹窗尚未提供。资源导航由 [WbTree](wb-tree.md) 提供，保存、失败回滚与重试由[示例应用](../example/lib/workspace.dart)负责。Flutter 3.44.9 的 RawAutocomplete 在没有候选时关闭浮层，本组件需要在没有候选时继续显示加载、无结果和可重试错误，因此使用 EditableText、OverlayPortal 和独立的请求状态。参见与 Flutter Autocomplete 和 dropdown_search 的[对照记录](comparison.md)。
