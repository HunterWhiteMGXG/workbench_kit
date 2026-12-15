import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit_example/main.dart';
import 'package:workbench_kit_example/members.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('WorkbenchSC')
      ..addFont(rootBundle.load('assets/fonts/WorkbenchSC.ttf'));
    await loader.load();
  });
  testWidgets('Copy uses the current settings and the public API', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 850);
    addTearDown(tester.view.reset);
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(const WorkbenchExample());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('综合示例'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('紧凑'));
    await tester.tap(find.text('只读'));
    await tester.tap(find.text('代码'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('复制代码'));
    await tester.pumpAndSettle();
    expect(copied, contains('WbSelect<Member, String>'));
    expect(copied, contains('WbDensity.compact'));
    expect(copied, contains('readOnly: true'));
  });
  for (final width in [360, 800, 1280]) {
    testWidgets('Gallery fits a $width px viewport', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), 850);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const WorkbenchExample());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('综合示例'));
      await tester.pumpAndSettle();
      expect(find.text('WbSelect'), findsOneWidget);
      expect(find.text('p-01'), findsOneWidget);
      await tester.tapAt(tester.getCenter(find.byType(MemberRow)));
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
      await tester.tap(find.text('设计系统'));
      await tester.pumpAndSettle();
      expect(find.text('WbTheme'), findsOneWidget);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('Typography'), findsOneWidget);
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Code'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('WbSelect<Member, String>', findRichText: true),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
