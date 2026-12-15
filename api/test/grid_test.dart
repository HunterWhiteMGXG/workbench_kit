import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

class _Data extends WbGridAdapter {
  int reads = 0, attempts = 0;
  bool fail = false;
  Completer<void>? lock;
  final saved = <WbGridCell, String>{};
  @override
  int get rowCount => 10000;
  @override
  List<WbGridColumn> columns = const [
    WbGridColumn('A'),
    WbGridColumn('B'),
    WbGridColumn('ID', editable: false),
  ];
  @override
  String valueAt(WbGridCell cell) {
    reads++;
    return saved[cell] ?? '${cell.row}.${cell.column}';
  }

  @override
  String? validate(WbGridCell cell, String text) =>
      text == 'bad' ? 'Not allowed' : null;
  @override
  Future<void> commit(Map<WbGridCell, String> changes) async {
    attempts++;
    if (fail) throw StateError('offline');
    await lock?.future;
    saved.addAll(changes);
  }
}

Future<void> press(
  WidgetTester t,
  LogicalKeyboardKey key, {
  bool ctrl = false,
  bool shift = false,
}) async {
  if (ctrl) await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(key);
  if (ctrl) await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.pumpAndSettle();
}

void main() {
  late _Data data;
  late FocusNode focus;
  String clipboard = '';
  late WbGridSelection selection;
  Future<void> mount(
    WidgetTester t, {
    WbGridSelection? initial,
    bool numbers = false,
    WbGridCellBuilder? builder,
  }) async {
    focus = FocusNode();
    addTearDown(focus.dispose);
    data = _Data();
    if (builder != null) {
      data.columns = [
        WbGridColumn('A', cellBuilder: builder),
        ...data.columns.skip(1),
      ];
    }
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard =
            (call.arguments as Map<Object?, Object?>)['text']! as String;
      }
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 380,
              height: 320,
              child: WbDataGrid(
                adapter: data,
                label: 'Sizes',
                showRowNumbers: numbers,
                initialSelection: initial,
                rowHeight: numbers ? 56 : null,
                focusNode: focus,
                onSelectionChanged: (v) => selection = v,
              ),
            ),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await t.pumpAndSettle();
  }

  testWidgets(
    'Visual cells and row numbers do not change copied data or editing',
    (t) async {
      await mount(
        t,
        numbers: true,
        initial: const WbGridSelection(
          (row: 1, column: 1),
          (row: 0, column: 0),
        ),
        builder: (_, cell, text) => Row(
          children: [
            const Icon(Icons.image),
            Expanded(child: text),
          ],
        ),
      );
      expect(find.byIcon(Icons.image), findsWidgets);
      expect(find.text('#'), findsOneWidget);
      expect(
        t.getCenter(find.text('1.0')).dy - t.getCenter(find.text('0.0')).dy,
        56,
      );
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '0.0\t0.1\n1.0\t1.1');
      await press(t, LogicalKeyboardKey.f2);
      await t.enterText(find.byType(EditableText), 'updated');
      await press(t, LogicalKeyboardKey.enter);
      expect(data.saved[(row: 0, column: 0)], 'updated');
    },
  );

  testWidgets(
    'Invalid endpoints fall back and dragging backwards respects the row gutter',
    (t) async {
      await mount(
        t,
        numbers: true,
        initial: const WbGridSelection(
          (row: 0, column: 4),
          (row: 2, column: 0),
        ),
      );
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '0.0');
      final gesture = await t.startGesture(
        t.getCenter(find.text('2.1')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(t.getCenter(find.text('1.0')));
      await gesture.up();
      await t.pumpAndSettle();
      expect(selection.anchor, (row: 2, column: 1));
      expect(selection.active, (row: 1, column: 0));
      expect(selection.cellCount, 4);
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '1.0\t1.1\n2.0\t2.1');
    },
  );

  testWidgets(
    'A single empty cell round trips without clearing an empty clipboard',
    (t) async {
      await mount(t);
      data.saved[(row: 0, column: 0)] = '';
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '""');
      await press(t, LogicalKeyboardKey.arrowDown);
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(data.saved[(row: 1, column: 0)], '');
      clipboard = '';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(data.attempts, 1);
    },
  );

  testWidgets(
    'A delayed clipboard read expires on blur, even after focus returns',
    (t) async {
      await mount(t);
      final result = Completer<Map<String, String>>();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? result.future : null,
      );
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      focus.unfocus();
      await t.pumpAndSettle();
      focus.requestFocus();
      await t.pumpAndSettle();
      result.complete({'text': 'stale'});
      await t.pumpAndSettle();
      expect(data.attempts, 0);
    },
  );

  testWidgets('Tab and Shift+Tab advance only after a successful edit', (
    t,
  ) async {
    await mount(t);
    await press(t, LogicalKeyboardKey.f2);
    await t.enterText(find.byType(EditableText), 'bad');
    await press(t, LogicalKeyboardKey.tab);
    expect(selection.active, (row: 0, column: 0));
    expect(data.attempts, 0);
    await press(t, LogicalKeyboardKey.f2);
    await t.enterText(find.byType(EditableText), 'fixed');
    data.lock = Completer<void>();
    await press(t, LogicalKeyboardKey.tab);
    expect(selection.active, (row: 0, column: 0));
    data.lock!.complete();
    await t.pumpAndSettle();
    expect(selection.active, (row: 0, column: 1));
    await press(t, LogicalKeyboardKey.f2);
    await press(t, LogicalKeyboardKey.tab, shift: true);
    expect(selection.active, (row: 0, column: 0));
    expect(data.saved[(row: 0, column: 0)], 'fixed');
  });

  testWidgets(
    'Shift selection, copy a TSV rectangle, scroll lazily to bottom right',
    (t) async {
      await mount(t);
      expect(data.reads, lessThan(180));
      await press(t, LogicalKeyboardKey.arrowDown, shift: true);
      await press(t, LogicalKeyboardKey.arrowRight, shift: true);
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '0.0\t0.1\n1.0\t1.1');
      await press(t, LogicalKeyboardKey.end, ctrl: true);
      expect(selection.active, (row: 9999, column: 2));
      expect(find.text('9999.2'), findsOneWidget);
      await press(t, LogicalKeyboardKey.enter);
      expect(find.text('Read only'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
      expect(data.reads, lessThan(800));
    },
  );

  testWidgets(
    'Quoted TSV round trip preserves tabs, quotes, embedded lines and an empty cell',
    (t) async {
      await mount(t);
      clipboard = '"a\tb"\t"c""d"\r\n"line\nnext"\t\r\n';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(data.saved.values, ['a\tb', 'c"d', 'line\nnext', '']);
      await press(t, LogicalKeyboardKey.arrowRight, shift: true);
      await press(t, LogicalKeyboardKey.arrowDown, shift: true);
      await press(t, LogicalKeyboardKey.keyC, ctrl: true);
      expect(clipboard, '"a\tb"\t"c""d"\n"line\nnext"\t');
    },
  );

  testWidgets(
    'Malformed TSV is atomic and Shift+PageDown extends the selection',
    (t) async {
      await mount(t);
      for (final text in ['ok\t"open', '"quoted"extra', 'one\ttwo\tthree']) {
        clipboard = text;
        await press(t, LogicalKeyboardKey.keyV, ctrl: true);
        expect(data.attempts, 0);
      }
      await press(t, LogicalKeyboardKey.pageDown, shift: true);
      expect(selection.top, 0);
      expect(selection.bottom, greaterThan(1));
      await press(t, LogicalKeyboardKey.pageUp);
      expect(selection.bottom, 0);
    },
  );

  testWidgets(
    'Cancelling a correction keeps the failed paste until explicitly discarded',
    (t) async {
      await mount(t);
      clipboard = 'good\tbad';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      await press(t, LogicalKeyboardKey.f2);
      t.testTextInput.enterText('cancel me');
      await press(t, LogicalKeyboardKey.escape);
      expect(find.text('bad'), findsOneWidget);
      expect(find.text('good'), findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      expect(find.text('good'), findsNothing);
      expect(data.saved, isEmpty);
    },
  );

  testWidgets(
    'Paste rejects overflow and read-only columns before submitting',
    (t) async {
      await mount(t);
      clipboard = 'ok\tok\tblocked';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(find.text('Read only'), findsOneWidget);
      await press(t, LogicalKeyboardKey.end, ctrl: true);
      await press(t, LogicalKeyboardKey.home);
      clipboard = 'last\nextra';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(find.text('Invalid cell'), findsOneWidget);
      expect(data.attempts, 0);
    },
  );

  testWidgets(
    'Invalid paste stays atomic and correction submits every cell once',
    (t) async {
      await mount(t);
      clipboard = 'one\ttwo\r\nthree\tbad\r\n';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(data.attempts, 0);
      expect(find.textContaining('Not allowed'), findsOneWidget);
      expect(selection.active, (row: 1, column: 1));
      await press(t, LogicalKeyboardKey.f2);
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      t.testTextInput.enterText('four');
      await t.pump();
      await press(t, LogicalKeyboardKey.enter);
      expect(data.attempts, 1);
      expect(data.saved.length, 4);
      expect(data.saved[(row: 1, column: 1)], 'four');
      expect(data.saved[(row: 0, column: 1)], 'two');
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets(
    'Cancel draft, lock concurrent edits and retry after persistence error',
    (t) async {
      await mount(t);
      await press(t, LogicalKeyboardKey.enter);
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      t.testTextInput.enterText('uncommitted');
      await t.pump();
      await press(t, LogicalKeyboardKey.escape);
      expect(data.attempts, 0);
      expect(find.text('0.0'), findsOneWidget);
      data.fail = true;
      clipboard = 'retry me';
      await press(t, LogicalKeyboardKey.keyV, ctrl: true);
      expect(find.text('Operation failed'), findsOneWidget);
      data.fail = false;
      data.lock = Completer<void>();
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.enter);
      expect(data.attempts, 2);
      expect(find.byType(EditableText), findsNothing);
      data.lock!.complete();
      await t.pumpAndSettle();
      expect(data.saved.values, ['retry me']);
    },
  );
}
