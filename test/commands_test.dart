import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

Future<void> press(
  WidgetTester t,
  LogicalKeyboardKey key, {
  LogicalKeyboardKey? modifier,
}) async {
  if (modifier != null) await t.sendKeyDownEvent(modifier);
  await t.sendKeyEvent(key);
  if (modifier != null) await t.sendKeyUpEvent(modifier);
  await t.pumpAndSettle();
}

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets(
    'Open palette follows scope changes and preserves a command by ID',
    (t) async {
      final calls = <String>[];
      var reversed = false;
      late StateSetter refresh;
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, setState) {
              refresh = setState;
              final items = [
                for (final id in ['A', 'B', 'C'])
                  WbCommand(
                    id: id,
                    label: id,
                    disabledReason: () => id == 'C' && reversed ? 'Busy' : null,
                    run: () => calls.add(id),
                  ),
              ];
              return WbCommandScope(
                commands: reversed
                    ? [items.last, items.first, items[1]]
                    : items,
                child: const WbCommandPalette(),
              );
            },
          ),
        ),
      );
      await t.tap(find.text('Search commands'));
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.arrowDown);
      refresh(() => reversed = true);
      await t.pumpAndSettle();
      expect(find.text('Busy'), findsOneWidget);
      await press(t, LogicalKeyboardKey.enter);
      expect(calls, ['B']);
    },
  );

  testWidgets('Removing the menu owner dismisses only its dialog', (t) async {
    var show = true;
    late StateSetter update;
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, set) {
              update = set;
              if (!show) return const Text('Other project');
              return WbCommandScope(
                commands: [
                  WbCommand(
                    id: 'a',
                    label: 'Run',
                    run: () => fail('disposed command'),
                  ),
                ],
                child: WbContextMenu(
                  items: const [WbMenuItem.command('a')],
                  child: const Text('Menu target'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await t.tap(
      find.text('Menu target'),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await t.pumpAndSettle();
    expect(find.text('Run'), findsOneWidget);
    unawaited(
      nav.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('New route')),
        ),
      ),
    );
    await t.pumpAndSettle();
    update(() => show = false);
    await t.pumpAndSettle();
    expect(find.text('New route'), findsOneWidget);
    nav.currentState!.pop();
    await t.pumpAndSettle();
    expect(find.text('Run'), findsNothing);
    expect(find.text('Other project'), findsOneWidget);
    expect(nav.currentState!.canPop(), isFalse);
  });

  testWidgets(
    'Commands respect shadowing, availability, busy state and focus scope',
    (t) async {
      final calls = <String>[];
      final busy = Completer<void>();
      bool enabled = true;
      final inner = GlobalKey<WbCommandScopeState>();
      const binding = SingleActivator(LogicalKeyboardKey.keyR, control: true);
      await t.pumpWidget(
        host(
          WbCommandScope(
            commands: [
              WbCommand(
                id: 'run',
                label: 'Parent',
                shortcut: binding,
                run: () => calls.add('outer'),
              ),
            ],
            child: WbCommandScope(
              key: inner,
              commands: [
                WbCommand(
                  id: 'run',
                  label: 'Child',
                  shortcut: binding,
                  disabledReason: () => enabled ? null : 'Blocked',
                  run: () async {
                    calls.add('inner');
                    await busy.future;
                  },
                ),
              ],
              child: Focus(autofocus: true, child: const Text('Target')),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await press(
        t,
        LogicalKeyboardKey.keyR,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(calls, ['inner']);
      expect(await inner.currentState!.execute('run'), isFalse);
      busy.complete();
      await t.pumpAndSettle();
      enabled = false;
      await press(
        t,
        LogicalKeyboardKey.keyR,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(calls, ['inner']);
      expect(inner.currentState!.recent, ['run']);
      await press(
        t,
        LogicalKeyboardKey.keyK,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Blocked'), findsOneWidget);
      expect(find.text('Parent'), findsNothing);
      await press(t, LogicalKeyboardKey.escape);
    },
  );

  testWidgets(
    'Palette queries labels and keywords, skips disabled, rechecks on dispatch',
    (t) async {
      bool allowed = true;
      final calls = <int>[];
      await t.pumpWidget(
        host(
          WbCommandScope(
            commands: [
              WbCommand(
                id: 'locked',
                label: 'Disabled',
                group: 'View',
                disabledReason: () => 'Read only',
                run: () => calls.add(0),
              ),
              WbCommand(
                id: 'search',
                label: 'Search',
                keywords: const ['find'],
                group: 'View',
                disabledReason: () => allowed ? null : 'No longer available',
                run: () => calls.add(1),
              ),
            ],
            child: const WbCommandPalette(),
          ),
        ),
      );
      await t.tap(find.text('Search commands'));
      await t.pumpAndSettle();
      expect(find.text('Read only'), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'FIND');
      await t.pumpAndSettle();
      expect(find.text('Disabled'), findsNothing);
      allowed = false;
      await press(t, LogicalKeyboardKey.enter);
      expect(calls, isEmpty);
      allowed = true;
      await t.tap(find.text('Search commands'));
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.enter);
      expect(calls, [1]);
      expect(find.byType(EditableText), findsNothing);
    },
  );

  testWidgets(
    'Menu clamps, handles nested Escape and restores the invoking focus',
    (t) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      int calls = 0;
      await t.pumpWidget(
        host(
          WbCommandScope(
            commands: [
              WbCommand(
                id: 'apply',
                label: 'Apply',
                shortcutLabel: 'F4',
                run: () {
                  calls++;
                },
              ),
            ],
            child: WbContextMenu(
              items: const [
                WbMenuItem.submenu('Actions', [WbMenuItem.command('apply')]),
              ],
              child: Focus(
                autofocus: true,
                focusNode: focus,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tapAt(
        const Offset(792, 595),
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await t.pumpAndSettle();
      expect(t.getRect(find.text('Actions')).right, lessThan(800));
      await press(t, LogicalKeyboardKey.arrowRight);
      expect(find.text('F4'), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      expect(find.text('Actions'), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      expect(focus.hasPrimaryFocus, isTrue);
      await press(
        t,
        LogicalKeyboardKey.f10,
        modifier: LogicalKeyboardKey.shiftLeft,
      );
      await press(t, LogicalKeyboardKey.arrowRight);
      await press(t, LogicalKeyboardKey.enter);
      expect(calls, 1);
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('Local commands leave text field keystrokes alone', (t) async {
    int calls = 0;
    await t.pumpWidget(
      host(
        WbCommandScope(
          commands: [
            WbCommand(
              id: 'del',
              label: 'Delete',
              shortcut: const SingleActivator(LogicalKeyboardKey.delete),
              run: () {
                calls++;
              },
            ),
          ],
          child: const TextField(autofocus: true),
        ),
      ),
    );
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.delete);
    expect(calls, 0);
    await press(
      t,
      LogicalKeyboardKey.keyK,
      modifier: LogicalKeyboardKey.controlLeft,
    );
    expect(find.byType(EditableText), findsOneWidget);
  });

  testWidgets(
    'Explorer commits successful operations only, cancels delete and refreshes',
    (t) async {
      String name = 'Plan';
      int tries = 0;
      bool removed = false;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, update) => SizedBox(
              height: 320,
              width: 340,
              child: WbFileExplorer<String, String>(
                focusNode: focus,
                label: 'Files',
                roots: removed ? [] : const ['file'],
                idOf: (id) => id,
                labelOf: (_) => name,
                hasChildren: (_) => false,
                loadChildren: (_) => [],
                lookup: (id) => removed ? null : id,
                selectedId: 'file',
                expandedIds: const {},
                onSelected: (_) {},
                onExpandedChanged: (_) {},
                onRename: (item, next) async {
                  if (++tries == 1) {
                    await Future<void>.delayed(
                      const Duration(milliseconds: 250),
                    );
                    throw StateError('offline');
                  }
                  update(() => name = next);
                },
                onDelete: (id) => update(() => removed = true),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      focus.requestFocus();
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.f2);
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      t.testTextInput.enterText('Draft');
      await t.pump();
      await press(t, LogicalKeyboardKey.enter);
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('Operation failed'), findsOneWidget);
      expect(name, 'Plan');
      expect(find.text('Retry'), findsOneWidget);
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      await press(t, LogicalKeyboardKey.enter);
      expect(name, 'Draft');
      expect(focus.hasPrimaryFocus, isTrue);
      await press(t, LogicalKeyboardKey.delete);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(removed, isFalse);
      await press(t, LogicalKeyboardKey.delete);
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(find.text('No items'), findsOneWidget);
    },
  );
}
