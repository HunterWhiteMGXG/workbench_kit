# 搜索与资源树对照记录

2026-12-14 在 Windows x64 和 Flutter 3.50.3 的独立测试工程完成以下 3 项实验。输入法采用模拟组合范围。这些结果限于文中的版本与配置。第三方包只在对照工程中使用。

| 试验 | 观察 | 本库选择 |
| --- | --- | --- |
| A3a，Flutter Autocomplete | 输入 found 时构建了候选，改为 none 后候选视图关闭 | WbSelect 保持同一浮层承载空结果、错误和重试 |
| A3a，[dropdown_search 8.1.0](https://pub.dev/packages/dropdown_search/versions/8.1.0) | 设置零防抖并由加载器过滤。模拟组合文本 zhang 时触发了检索。先查 a 后查 ab，让 ab 先完成，最终存在 Older 和 Newer 两个文本节点。空结果及按 Tab 后仍有一个编辑框，Escape 后为零 | 保留请求代次、选字期间暂停检索和出浮层时明确交还焦点。该试验没有穷举插件的配置或扩展点 |
| A3b，[TreeSliver](https://api.flutter.dev/flutter/widgets/TreeSliver-class.html) | 100 个目录各有 99 个子项，全部预展开。240 × 260 视口首帧调用行构造器 13 次。收起第一分支后其首个子项离开可见树，并失去焦点 | 两种方案均可按需构建。当前 WbTree 还需要用稳定 ID 维持受控状态，在折叠后把活动行退回可见祖先。继续使用当前可见行索引 |

## 复现

建一个空目录，将以下两段代码分别保存为 pubspec.yaml 和 test/comparison_test.dart，在该目录运行 flutter pub get 和 flutter test -r expanded。测试中打印的构造次数和事件观察用于对照，未纳入库的通过数。

```yaml
name: wb_alternatives
publish_to: none
environment:
  sdk: ^3.12.2
dependencies:
  flutter:
    sdk: flutter
  dropdown_search: 8.1.0
  material_ui: 1.13.0
dev_dependencies:
  flutter_test:
    sdk: flutter
```

```dart
import 'dart:async';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('A3a RawAutocomplete closes the empty option view', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Autocomplete<String>(
            optionsBuilder: (v) => v.text == 'found' ? ['One'] : const [],
            optionsViewBuilder: (_, _, _) => const Text('Results'),
          ),
        ),
      ),
    );
    final field = find.byType(EditableText);
    await t.enterText(field, 'found');
    await t.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);
    await t.enterText(field, 'none');
    await t.pumpAndSettle();
    expect(find.text('Results'), findsNothing);
  });
  testWidgets('A3a observe default query ordering and IME events', (t) async {
    final previous = Completer<List<String>>();
    final next = Completer<List<String>>();
    final queries = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: DropdownSearch<String>(
                items: (q, _) {
                  queries.add(q);
                  if (q == 'a') return previous.future;
                  if (q == 'ab') return next.future;
                  if (q == 'missing') return <String>[];
                  return ['One'];
                },
                popupProps: const PopupProps.menu(
                  showSearchBox: true,
                  disableFilter: true,
                  searchDelay: Duration.zero,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byType(DropdownSearch<String>));
    await t.pumpAndSettle();
    final field = find.byType(EditableText).last;
    await t.showKeyboard(field);
    t.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'zhang',
        selection: TextSelection.collapsed(offset: 5),
        composing: TextRange(start: 0, end: 5),
      ),
    );
    await t.pump(const Duration(milliseconds: 250));
    await t.enterText(field, 'a');
    await t.pump(const Duration(milliseconds: 150));
    await t.enterText(field, 'ab');
    await t.pump(const Duration(milliseconds: 150));
    next.complete(['Newer']);
    await t.pump(const Duration(milliseconds: 300));
    previous.complete(['Older']);
    await t.pumpAndSettle();
    debugPrint(
      'A3a requests=$queries, old=${find.text("Older").evaluate().length}, new=${find.text("Newer").evaluate().length}',
    );
    await t.enterText(field, 'missing');
    await t.pumpAndSettle();
    debugPrint(
      'A3a empty, editables=${find.byType(EditableText).evaluate().length}',
    );
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    debugPrint(
      'A3a Tab, editables=${find.byType(EditableText).evaluate().length}',
    );
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    debugPrint(
      'A3a Escape, editables=${find.byType(EditableText).evaluate().length}',
    );
    expect(queries, contains('ab'));
  });
  testWidgets('A3b TreeSliver, 10000 rows and focus on collapse', (t) async {
    final tree = List.generate(
      100,
      (i) => TreeSliverNode(
        'folder$i',
        expanded: true,
        children: List.generate(99, (j) => TreeSliverNode('item$i-$j')),
      ),
    );
    final controller = TreeSliverController();
    var builds = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 240,
            height: 260,
            child: CustomScrollView(
              slivers: [
                TreeSliver(
                  controller: controller,
                  tree: tree,
                  treeNodeBuilder: (_, node, _) {
                    builds++;
                    if (node.content == 'item0-0')
                      return Focus(
                        focusNode: focus,
                        child: const Text('First'),
                      );
                    return Text('${node.content}');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    debugPrint('A3b initial builders=$builds');
    expect(builds, lessThan(100));
    focus.requestFocus();
    await t.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    controller.collapseNode(tree.first);
    await t.pumpAndSettle();
    debugPrint(
      'A3b child after collapse=${find.text("First").evaluate().length}, focus=${focus.hasPrimaryFocus}',
    );
    expect(tree.first.isExpanded, isFalse);
  });
}
```
