import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:workbench_kit_example/asset_grid.dart';
import 'package:workbench_kit_example/catalog.dart';
import 'package:workbench_kit_example/main.dart';
import 'package:workbench_kit_example/members.dart';

Future<void> start(WidgetTester t, Size size, {double scale = 1}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(const WorkbenchExample());
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> navigate(WidgetTester t, Component item) async {
  final nav = find.byKey(ValueKey('nav-${item.api}'));
  if (nav.evaluate().isEmpty) {
    await tap(t, find.byTooltip(RegExp('组件目录|Component catalog')));
  }
  await tap(t, nav);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final face in ['WorkbenchSC', 'RobotoMono']) {
      final file = face == 'RobotoMono' ? 'RobotoMono-Regular' : face;
      await (FontLoader(
        face,
      )..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
  });

  testWidgets(
    'The gallery drives real components, updates code, and resets each example',
    (t) async {
      await start(t, const Size(1487, 1058));
      final messenger = t.binding.defaultBinaryMessenger;
      String? copied;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      for (final item in Component.values) {
        await navigate(t, item);
        final type = switch (item) {
          Component.grid => WbDataGrid,
          Component.select => WbSelect<Member, String>,
          Component.form => WbForm,
          Component.tree => WbTree<Asset, String>,
          Component.files => WbFileExplorer<Asset, String>,
          Component.properties => WbPropertyGrid,
          Component.split => WbSplitView,
          Component.dock => WbDockLayout,
          Component.menu => WbContextMenu,
          Component.palette => WbCommandPalette,
        };
        expect(find.byType(type), findsWidgets, reason: item.api);
        final option = find.byKey(const ValueKey('parameter'));
        expect(t.widget<Switch>(option).value, item.defaultFlag);
        await tap(t, option);
        if (item.hasDensity) await tap(t, find.text('紧凑'));
        await tap(t, find.byKey(const ValueKey('copy-code')));
        expect(copied, contains(item.api));
        expect(copied, contains(item.argument));
        if (item == Component.grid) {
          expect(copied, contains('readOnly: true'));
          expect(copied, contains('rowHeight: 44'));
        }
        await t.pump(const Duration(seconds: 3));
        await tap(t, find.text('API 文档'));
        expect(find.text(item.parameters.first.$1), findsWidgets);
        await tap(t, find.text('交互示例'));
        expect(t.widget<Switch>(option).value, !item.defaultFlag);
        await tap(t, find.text('重置'));
        expect(t.widget<Switch>(option).value, item.defaultFlag);
        expect(t.takeException(), isNull);
      }
    },
  );

  testWidgets('The last row clears the shortcut bar on a 720p screen', (
    t,
  ) async {
    await start(t, const Size(1280, 720));
    final list = find.descendant(
      of: find.byType(WbDataGrid),
      matching: find.byType(ListView),
    );
    expect(
      t.getBottomLeft(find.text('Icon.svg')).dy,
      lessThanOrEqualTo(t.getBottomLeft(list).dy),
    );
    expect(find.text('Icon.svg').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'Drag selects a rectangle, F2 commits and preview settings preserve edits',
    (t) async {
      await start(t, const Size(1366, 768));
      expect(find.text('已选 6 个单元格'), findsOneWidget);
      final drag = await t.startGesture(
        t.getCenter(find.text('2400')),
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveTo(t.getCenter(find.text('630')));
      await drag.up();
      await t.pumpAndSettle();
      expect(find.text('已选 6 个单元格'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.f2);
      await t.pumpAndSettle();
      final editor = find.byType(EditableText);
      expect(t.widget<EditableText>(editor).controller.text, '630');
      await t.enterText(editor, '740');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      await tap(t, find.text('紧凑'));
      await tap(t, find.byKey(const ValueKey('parameter')));
      expect(t.widget<WbDataGrid>(find.byType(WbDataGrid)).readOnly, isTrue);
      await tap(t, find.byTooltip('全屏预览'));
      await tap(t, find.byTooltip('退出全屏'));
      await tap(t, find.text('API 文档'));
      await tap(t, find.text('交互示例'));
      expect(find.text('740'), findsOneWidget);
      await tap(t, find.text('重置'));
      expect(find.text('630'), findsOneWidget);
    },
  );

  testWidgets(
    'Search by class name with Ctrl K, quick start and example navigation',
    (t) async {
      await start(t, const Size(1280, 800));
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyK);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      await t.enterText(find.byType(EditableText), 'WbDockLayout');
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.byType(WbDockLayout), findsOneWidget);
      await tap(t, find.text('快速开始'));
      expect(
        find.textContaining('flutter pub add', findRichText: true),
        findsWidgets,
      );
      await tap(t, find.text('设计系统'));
      expect(find.text('WbTheme'), findsOneWidget);
      await tap(t, find.byTooltip('组件目录'));
      expect(find.byType(WbDataGrid), findsOneWidget);
    },
  );

  testWidgets('Menus and palette execute against the current preview', (
    t,
  ) async {
    await start(t, const Size(1280, 850));
    for (final item in [Component.menu, Component.palette]) {
      await navigate(t, item);
      await tap(t, find.text(item == Component.menu ? '打开菜单' : '打开命令面板'));
      await tap(t, find.text('下一张'));
      expect(find.text('Splash.png'), findsOneWidget);
    }
  });

  testWidgets(
    'Select, form, properties and explorer change the preview model',
    (t) async {
      await start(t, const Size(1380, 900));
      await navigate(t, Component.select);
      await t.tapAt(t.getCenter(find.byType(MemberRow)));
      await t.pumpAndSettle();
      await t.enterText(find.byType(EditableText), '张伟');
      await t.pump(const Duration(milliseconds: 260));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(t.widget<MemberRow>(find.byType(MemberRow)).member.id, 'p-04');

      await navigate(t, Component.form);
      await t.enterText(find.byType(EditableText).last, 'bad slug');
      await t.pumpAndSettle();
      await tap(t, find.text('保存更改'));
      expect(find.text('仅限小写字母、数字和短横线'), findsOneWidget);
      await t.enterText(find.byType(EditableText).last, 'hero-1');
      await t.pumpAndSettle();
      await tap(t, find.text('保存更改'));
      expect(find.text('已保存'), findsOneWidget);

      await navigate(t, Component.properties);
      await tap(t, find.byKey(const ValueKey('parameter')));
      expect(find.text('公开访问'), findsOneWidget);
      expect(find.text('访问路径'), findsNothing);

      await navigate(t, Component.files);
      // WbTree owns the pointer target and ignores its decorative label.
      await t.tapAt(t.getCenter(find.text('Splash.png')));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.f2);
      await t.pumpAndSettle();
      await t.enterText(find.byType(EditableText), 'Launch.png');
      await tap(t, find.text('确认'));
      expect(find.text('Launch.png'), findsOneWidget);
    },
  );

  testWidgets(
    'Tree selection updates both layout previews and survives an axis change',
    (t) async {
      await start(t, const Size(1400, 950));
      for (final item in [Component.tree, Component.split, Component.dock]) {
        await navigate(t, item);
        await t.tapAt(t.getCenter(find.text('Poster.png')));
        await t.pumpAndSettle();
        expect(
          t
              .widget<WbTree<Asset, String>>(find.byType(WbTree<Asset, String>))
              .selectedId,
          'poster',
        );
        if (item.isLayout) {
          expect(find.text('1080 × 1440 px'), findsOneWidget);
          await tap(t, find.byKey(const ValueKey('parameter')));
          expect(find.text('1080 × 1440 px'), findsOneWidget);
        }
      }
    },
  );

  for (final (width, scale) in [
    (360.0, 1.0),
    (360.0, 2.0),
    (800.0, 1.0),
    (1120.0, 1.15),
  ]) {
    testWidgets(
      'All examples at $width px and $scale text scale in light English UI',
      (t) async {
        await start(t, Size(width, 850), scale: scale);
        await tap(t, find.byTooltip('浅色模式'));
        await tap(t, find.byTooltip('切换到英文'));
        for (final item in Component.values) {
          await navigate(t, item);
          expect(t.takeException(), isNull, reason: item.api);
          await tap(t, find.byKey(const ValueKey('parameter')));
          expect(t.takeException(), isNull, reason: item.api);
        }
      },
    );
  }
}
