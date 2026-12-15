import 'dart:io';
import 'dart:isolate';

/// Exercises the documented snippets in a clean, standalone Flutter host.
/// Run from the repository root after flutter pub get.
Future<void> main() async {
  final root = Directory.current;
  final host = Directory('.dart_tool').createTempSync('wb_host_');
  final path = host.path;
  for (final name in ['lib', 'test']) {
    Directory('$path/$name').createSync();
  }
  File('$path/pubspec.yaml').writeAsStringSync('''
name: wb_clean_host
publish_to: none
environment:
  sdk: ^3.12.2
dependencies:
  flutter:
    sdk: flutter
  workbench_kit:
    path: "../../"
dev_dependencies:
  flutter_test:
    sdk: flutter
''');
  final docs = Directory('docs').existsSync() ? 'docs' : 'doc';
  final snippet = RegExp(r'```dart\s*([\s\S]+?)```');
  for (final name in ['select', 'tree', 'commands']) {
    final file = name == 'commands' ? 'components' : 'wb-$name';
    final doc = File('${root.path}/$docs/$file.md').readAsStringSync();
    File(
      '$path/lib/$name.dart',
    ).writeAsStringSync(snippet.firstMatch(doc)!.group(1)!);
  }
  File('$path/test/independent_test.dart').writeAsStringSync(r'''
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:wb_clean_host/select.dart';
import 'package:wb_clean_host/tree.dart';
import 'package:wb_clean_host/commands.dart';

Widget app(Widget child) => WidgetsApp(
  color: const Color(0xff245bd6),
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings, pageBuilder: (context, _, _) => builder(context)),
  home: Center(child: SizedBox(width: 280, child: WbTheme(
    data: WbThemeData.dark.copyWith(density: WbDensity.compact), child: child))),
);

void main() {
  testWidgets('Chooser on its own', (t) async {
    await t.pumpWidget(app(OwnerField(search: (_) async => [
      (id: 42, name: 'Lee', team: 'Product', active: true),
    ])));
    await t.tap(find.text('Select an option'));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Lee · Product'), findsOneWidget);
  });
  testWidgets('Tree on its own', (t) async {
    await t.pumpWidget(app(const ProjectFiles()));
    await t.pumpAndSettle();
    await t.tapAt(t.getCenter(find.text('启动图')));
    await t.pumpAndSettle();
    expect(t.widget<WbTree<FileItem,String>>(find.byType(WbTree<FileItem,String>)).selectedId,'splash');
  });
  testWidgets('Commands on their own', (t) async {
    var saves = 0;
    await t.pumpWidget(app(tools(() => saves++, () => saves > 0)));
    await t.pumpAndSettle();
    final scope = WbCommandScope.of(t.element(find.byType(WbCommandPalette)));
    expect(await scope.execute('save'), isTrue);
    expect(await scope.execute('save'), isFalse);
    expect(saves, 1);
  });
}
''');
  final sdk = File.fromUri(
    (await Isolate.resolvePackageUri(
      Uri.parse('package:flutter/widgets.dart'),
    ))!,
  ).parent.parent.parent.parent;
  final executable =
      '${sdk.path}/bin/flutter${Platform.isWindows ? ".bat" : ""}';
  for (final args in [
    ['pub', 'get', '--offline'],
    ['analyze', '--no-pub'],
    ['test', '--no-pub', '-r', 'expanded'],
  ]) {
    final p = await Process.start(
      executable,
      args,
      workingDirectory: host.absolute.path,
      runInShell: Platform.isWindows,
      mode: ProcessStartMode.inheritStdio,
    );
    final code = await p.exitCode;
    if (code != 0) {
      exitCode = code;
      return;
    }
  }
  stdout.writeln('Verified in ${host.path}');
}
