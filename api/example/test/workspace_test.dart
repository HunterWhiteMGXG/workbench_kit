import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:workbench_kit_example/main.dart';
import 'package:workbench_kit_example/members.dart';
import 'package:workbench_kit_example/resources.dart';

typedef FileTree = WbTree<Resource, String>;
typedef Owner = WbSelect<Member, String>;

Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

Future<void> click(WidgetTester t, Finder target) async {
  await t.tapAt(t.getCenter(target));
  await t.pumpAndSettle();
}

Finder row(String name) =>
    find.descendant(of: find.byType(FileTree), matching: find.text(name));

Future<void> start(
  WidgetTester t, {
  String tab = '工作台',
  double width = 1280,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 950);
  addTearDown(t.view.reset);
  await t.pumpWidget(const WorkbenchExample());
  await t.pumpAndSettle();
  await click(t, find.byTooltip('综合示例'));
  await click(t, find.text(tab));
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle();
}

Future<void> chooseDesign(WidgetTester t) async {
  await click(t, find.byType(MemberRow));
  await t.enterText(find.byType(EditableText), '张伟');
  await t.pump(const Duration(milliseconds: 210));
  await t.pump(const Duration(milliseconds: 100));
  await t.pumpAndSettle();
  await click(
    t,
    find.byWidgetPredicate((w) => w is MemberRow && w.member.id == 'p-04'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('WorkbenchSC')
      ..addFont(rootBundle.load('assets/fonts/WorkbenchSC.ttf'));
    await loader.load();
  });

  testWidgets('S02 slow broader search cannot replace the newer name filter', (
    t,
  ) async {
    await start(t);
    await click(t, find.text('搜索乱序'));
    await click(t, find.byType(MemberRow));
    final search = find.byType(EditableText);
    await t.enterText(search, '张');
    await t.pump(const Duration(milliseconds: 230));
    await t.enterText(search, '张伟');
    await t.pump(const Duration(milliseconds: 220));
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    Finder candidate(String id) =>
        find.byWidgetPredicate((w) => w is MemberRow && w.member.id == id);
    expect(candidate('p-04'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 700));
    await t.pumpAndSettle();
    expect(candidate('p-09'), findsNothing);
    expect(candidate('p-04'), findsOneWidget);
    await press(t, LogicalKeyboardKey.escape);
  });

  testWidgets(
    'Menus, palette and shortcuts use the current file and open one selector',
    (t) async {
      await start(t);
      await t.tapAt(
        t.getCenter(row('启动图')),
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await t.pumpAndSettle();
      expect(find.text('f-splash'), findsOneWidget);
      await click(t, find.text('复制'));
      expect(find.text('复制资源 ID'), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      await click(t, find.text('更换负责人'));
      expect(find.byType(EditableText), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      await click(t, row('首页封面'));
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await press(t, LogicalKeyboardKey.keyK);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.enterText(find.byType(EditableText), '更换负责人');
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.enter);
      expect(find.byType(EditableText), findsOneWidget);
      expect(find.text('f-cover'), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await press(t, LogicalKeyboardKey.keyE);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(find.byType(EditableText), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
    },
  );

  testWidgets(
    'Studio shares a draft across panels, validates, recovers and restores a layout',
    (t) async {
      await start(t, tab: '多面板');
      await t.enterText(find.byType(EditableText).first, 'Summer');
      await t.enterText(find.byType(EditableText).last, 'admin');
      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('该路径已被占用'), findsOneWidget);
      await click(t, find.text('属性'));
      expect(find.text('Summer'), findsOneWidget);
      expect(find.text('多个值'), findsOneWidget);
      await click(t, find.text('WebP'));
      await click(t, find.text('发布表单'));
      await t.enterText(find.byType(EditableText).last, 'summer');
      await click(t, find.text('下次操作失败'));
      await click(t, find.text('保存更改'));
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 420));
      }
      await t.pumpAndSettle();
      expect(find.text('保存失败'), findsOneWidget);
      await click(t, find.text('重试'));
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 420));
      }
      await t.pumpAndSettle();
      expect(find.text('已保存'), findsOneWidget);
      await click(t, find.text('尺寸表'));
      await click(t, find.byTooltip('保存布局'));
      await click(t, find.text('发布表单'));
      await click(t, find.byTooltip('恢复布局'));
      expect(find.text('宽度 · px'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Studio context menu renames the secondary-clicked file and protects other drafts',
    (t) async {
      await start(t, tab: '多面板');
      await t.tapAt(
        t.getCenter(find.text('Splash.png')),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await t.pumpAndSettle();
      await click(t, find.text('重命名'));
      await t.enterText(find.byType(EditableText).last, 'Cover.png');
      await click(t, find.text('确认'));
      expect(find.text('名称无效或重复'), findsOneWidget);
      await t.enterText(find.byType(EditableText).last, 'Hero.png');
      await t.pumpAndSettle();
      await click(t, find.text('确认'));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(find.text('Hero.png'), findsAtLeastNWidgets(2));
      expect(find.text('Cover.png'), findsOneWidget);
    },
  );

  testWidgets('I01 pointer assignment survives a file switch during save', (
    t,
  ) async {
    await start(t);
    await chooseDesign(t);
    expect(find.text('保存中…'), findsOneWidget);
    expect(t.widget<Owner>(find.byType(Owner)).readOnly, isTrue);
    await click(t, row('启动图'));
    expect(find.text('f-splash'), findsOneWidget);
    expect(find.text('p-02'), findsOneWidget);
    expect(t.widget<Owner>(find.byType(Owner)).readOnly, isFalse);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('p-02'), findsOneWidget);
    await click(t, row('首页封面'));
    expect(find.text('p-04'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
  });

  testWidgets('I01 Tab to owner, confirm, Shift+Tab to tree, switch and return', (
    t,
  ) async {
    await start(t);
    final tree = t.widget<FileTree>(find.byType(FileTree)).focusNode!;
    tree.requestFocus();
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.tab);
    expect(
      t.widget<Owner>(find.byType(Owner)).focusNode!.hasPrimaryFocus,
      isTrue,
      reason:
          'Focus landed on ${FocusManager.instance.primaryFocus?.context?.describeOwnershipChain("target")}',
    );
    await press(t, LogicalKeyboardKey.enter);
    await t.enterText(find.byType(EditableText), '张伟');
    await t.pump(const Duration(milliseconds: 220));
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.arrowDown);
    await press(t, LogicalKeyboardKey.enter);
    expect(find.text('p-04'), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(t, LogicalKeyboardKey.tab);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(tree.hasPrimaryFocus, isTrue);
    await press(t, LogicalKeyboardKey.arrowDown);
    expect(find.text('f-cover'), findsOneWidget);
    await press(t, LogicalKeyboardKey.enter);
    expect(find.text('p-02'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await press(t, LogicalKeyboardKey.arrowUp);
    await press(t, LogicalKeyboardKey.enter);
    expect(find.text('p-04'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
  });

  testWidgets(
    'I02 rollback is local, only one retry, project guards stale saves',
    (t) async {
      await start(t);
      await click(t, find.text('保存失败'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      await chooseDesign(t);
      await click(t, row('启动图'));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('重试'), findsNothing);
      expect(find.text('p-02'), findsOneWidget);
      await click(t, row('首页封面'));
      expect(find.text('p-01'), findsOneWidget);
      final retry = t
          .widget<TextButton>(find.widgetWithText(TextButton, '重试'))
          .onPressed!;
      retry();
      retry();
      await t.pump();
      expect(find.text('重试'), findsNothing);
      expect(find.text('保存中…'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('p-04'), findsOneWidget);
      expect(find.text('已保存'), findsOneWidget);
      final field = t.widget<Owner>(find.byType(Owner));
      field.onChanged(null);
      await t.pump();
      await click(t, find.text('春季发布'));
      await click(t, find.text('秋季发布'));
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(find.text('秋季发布'), findsOneWidget);
      expect(find.text('p-02'), findsOneWidget);
      expect(find.text('未指派'), findsNothing);
      expect(find.text('重试'), findsNothing);
    },
  );

  testWidgets('I02 failed clear retains original and retry can save null', (
    t,
  ) async {
    await start(t);
    await click(t, find.text('保存失败'));
    final owner = t.widget<Owner>(find.byType(Owner));
    owner.focusNode!.requestFocus();
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.delete);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('p-01'), findsOneWidget);
    await click(t, find.text('重试'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('未指派'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
  });

  testWidgets(
    'T03 standalone tree retries, switches density and jumps to node 10000',
    (t) async {
      await start(t, tab: '树形视图');
      expect(find.byType(Owner), findsNothing);
      await click(t, find.text('加载失败'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      await click(t, find.text('加载失败 · 重试'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      await click(t, row('启动图'));
      expect(find.text('f-splash'), findsOneWidget);
      await click(t, find.text('紧凑行高'));
      expect(
        t.widget<FileTree>(find.byType(FileTree)).density,
        WbDensity.compact,
      );
      await click(t, find.text('万级树'));
      await click(t, row('文件 1–1'));
      await press(t, LogicalKeyboardKey.end);
      await press(t, LogicalKeyboardKey.enter);
      expect(find.text('f-99-98'), findsOneWidget);
    },
  );

  testWidgets('X02 large text and localization across tree and workspace', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await start(t, width: 1440);
    for (final width in [1440.0, 800.0, 360.0]) {
      t.view.physicalSize = Size(width, 1150);
      await t.pumpAndSettle();
      if (width < 900) {
        final details = find.text('查看当前文件');
        await t.ensureVisible(details);
        await click(t, details);
      }
      expect(find.text('p-01'), findsOneWidget);
      await click(t, find.text('EN'));
      expect(find.text('Saved'), findsOneWidget);
      await click(t, find.text('中文'));
      if (width < 900) {
        final back = find.text('返回资源');
        await t.ensureVisible(back);
        await click(t, back);
      }
      expect(t.takeException(), isNull);
    }
  });

  for (final width in [360.0, 800.0]) {
    testWidgets(
      'X02 compact workspace at $width, return and resize with selection',
      (t) async {
        await start(t, width: width);
        await click(t, row('启动图'));
        expect(find.text('p-02'), findsOneWidget);
        await click(t, find.text('返回资源'));
        expect(
          t.widget<FileTree>(find.byType(FileTree)).selectedId,
          'f-splash',
        );
        expect(
          t.widget<FileTree>(find.byType(FileTree)).focusNode!.hasPrimaryFocus,
          isTrue,
        );
        await click(t, find.text('查看当前文件'));
        expect(find.text('p-02'), findsOneWidget);
        t.view.physicalSize = const Size(1440, 1000);
        await t.pumpAndSettle();
        expect(row('启动图'), findsOneWidget);
        expect(find.text('p-02'), findsOneWidget);
        await click(t, find.byTooltip('浅色模式'));
        await click(t, find.text('EN'));
        expect(row('Splash screen'), findsOneWidget);
        expect(find.text('p-02'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
