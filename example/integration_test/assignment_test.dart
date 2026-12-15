import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:workbench_kit_example/main.dart' as app;
import 'package:workbench_kit_example/members.dart';
import 'package:workbench_kit_example/resources.dart';

import 'tree_scroll.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Select by department, switch resource, return and retry', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('综合示例'));
    await tester.pumpAndSettle();
    Future<void> open() async {
      await tester.tapAt(tester.getCenter(find.byType(MemberRow)));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.enterText(find.byType(EditableText), '张伟');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('p-04'), findsOneWidget);
    for (final id in ['p-02', 'p-04']) {
      await tester.tap(find.byTooltip('切换资源'));
      await tester.pumpAndSettle();
      expect(find.text(id), findsOneWidget);
    }
    await tester.tap(find.text('首次失败'));
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.textContaining('重试'));
    await tester.pumpAndSettle();
    expect(find.byType(MemberRow), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets('I01 keyboard assignment across the resource tree and select', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('综合示例'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('工作台'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    final tree = tester
        .widget<WbTree<Resource, String>>(find.byType(WbTree<Resource, String>))
        .focusNode!;
    tree.requestFocus();
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.home);
    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.enter);
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.enter);
    await tester.enterText(find.byType(EditableText), '张伟');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowDown);
    await press(LogicalKeyboardKey.enter);
    expect(find.text('p-04'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(tree.hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowDown);
    await press(LogicalKeyboardKey.enter);
    expect(find.text('p-02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.enter);
    expect(find.text('p-04'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
  });

  registerTreeScrollTest();

  testWidgets(
    'Studio validates drafts across tabs, edits sizes and restores a layout',
    (t) async {
      app.main();
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('综合示例'));
      await t.pumpAndSettle();
      Future<void> click(Finder element) async {
        await t.tapAt(t.getCenter(element));
        await t.pumpAndSettle();
      }

      await click(find.text('多面板'));
      await t.enterText(find.byType(EditableText).first, 'Release cover');
      await click(find.text('属性'));
      expect(find.text('Release cover'), findsOneWidget);
      await click(find.text('WebP'));
      await click(find.text('保存更改'));
      await t.pump(const Duration(milliseconds: 900));
      await t.pumpAndSettle();
      expect(find.text('已保存'), findsOneWidget);
      await click(find.text('尺寸表'));
      await click(find.byTooltip('保存布局'));
      await click(find.text('发布表单'));
      await click(find.byTooltip('恢复布局'));
      await click(find.text('1920'));
      await t.pump(const Duration(milliseconds: 350));
      await t.sendKeyEvent(LogicalKeyboardKey.f2);
      await t.pumpAndSettle();
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      await t.enterText(find.byType(EditableText), '2048');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump(const Duration(milliseconds: 550));
      await t.pumpAndSettle();
      expect(find.text('2048'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
    },
  );
}
