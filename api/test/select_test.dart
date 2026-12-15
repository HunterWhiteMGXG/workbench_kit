import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

typedef Person = ({int id, String name});
const lin = (id: 1, name: 'Lin');
const inactive = (id: 2, name: 'Inactive');
const zhang = (id: 3, name: 'Zhang');
const people = [lin, inactive, zhang];
final search = find.byType(EditableText);

Widget select({
  Key? key,
  Person? value,
  FocusNode? focus,
  ValueChanged<Person?>? change,
  FutureOr<List<Person>> Function(String)? load,
  Duration debounce = Duration.zero,
  bool enabled = true,
  bool readOnly = false,
  WbStrings? strings,
  WbDensity? density,
}) => SizedBox(
  width: 290,
  child: WbSelect<Person, int>(
    key: key,
    label: 'Owner',
    value: value,
    enabled: enabled,
    readOnly: readOnly,
    strings: strings,
    focusNode: focus,
    density: density,
    allowClear: true,
    debounce: debounce,
    idOf: (person) => person.id,
    labelOf: (person) => person.name,
    isOptionEnabled: (person) => person.id != 2,
    loadOptions:
        load ?? (query) => people.where((p) => p.name.contains(query)).toList(),
    onChanged: change ?? (_) {},
  ),
);

Widget host(Widget child, {Alignment alignment = Alignment.center}) =>
    MaterialApp(
      home: Scaffold(
        body: Align(alignment: alignment, child: child),
      ),
    );

Future<void> open(WidgetTester t, [String text = 'Select an option']) async {
  await t.tap(find.text(text));
  await t.pumpAndSettle();
  expect(search, findsOneWidget);
  expect(t.widget<EditableText>(search).focusNode.hasPrimaryFocus, isTrue);
}

Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'X03 Windows lets the initial loading cue finish without delaying options',
    (t) async {
      final result = Completer<List<Person>>();
      await t.pumpWidget(host(select(load: (_) => result.future)));
      await open(t);
      final initial = t.getSemantics(search);
      expect(initial.getSemanticsData().label, startsWith('Loading'));
      await t.pump(const Duration(milliseconds: 600));
      result.complete(people);
      await t.pumpAndSettle();
      expect(find.text('Zhang'), findsOneWidget);
      expect(t.getSemantics(search).id, initial.id);
      await t.pump(const Duration(seconds: 2));
      expect(t.getSemantics(search).id, isNot(initial.id));
      expect(
        t.getSemantics(search).getSemanticsData().label,
        startsWith('Lin'),
      );
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 an arrow cancels pending feedback without replaying an earlier item',
    (t) async {
      final result = Completer<List<Person>>();
      await t.pumpWidget(host(select(load: (_) => result.future)));
      await open(t);
      await t.pump(const Duration(milliseconds: 600));
      result.complete(people);
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.arrowDown);
      final updated = t.getSemantics(search).id;
      await t.pump(const Duration(seconds: 2));
      expect(t.getSemantics(search).id, updated);
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('Zhang'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'S03 Windows keeps one editor and a continuous IME composition across results',
    (t) async {
      final queries = <String>[];
      await t.pumpWidget(
        host(
          select(
            load: (q) {
              queries.add(q);
              return people;
            },
          ),
        ),
      );
      await open(t);
      final editor = t.state<EditableTextState>(search);
      final field = t.widget<EditableText>(search);
      await press(t, LogicalKeyboardKey.arrowDown);
      final before = t.getSemantics(search).id;
      t.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'zhang',
          selection: TextSelection.collapsed(offset: 5),
          composing: TextRange(start: 0, end: 5),
        ),
      );
      await t.pumpAndSettle();
      expect(t.getSemantics(search).id, before);
      expect(queries, ['']);
      t.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '张',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await t.pumpAndSettle();
      expect(t.getSemantics(search).id, isNot(before));
      expect(queries, ['', '张']);
      expect(t.state<EditableTextState>(search), same(editor));
      expect(field.focusNode.hasPrimaryFocus, isTrue);
      expect(field.controller.selection.baseOffset, 1);
      expect(field.controller.text, '张');
      expect(t.testTextInput.hasAnyClients, isTrue);
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 other platforms retain a live status without Windows announcements',
    (t) async {
      await t.pumpWidget(host(select(value: lin)));
      await open(t, 'Lin');
      await press(t, LogicalKeyboardKey.arrowDown);
      final status = t.getSemantics(find.bySemanticsLabel('Zhang, 3 of 3'));
      expect(status.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'X03 Windows announces results on retry, even for an empty query',
    (t) async {
      var attempts = 0;
      await t.pumpWidget(
        host(
          select(
            value: lin,
            strings: WbStrings.chinese.copyWith(),
            load: (_) {
              if (++attempts == 1) throw StateError('offline');
              return people;
            },
          ),
        ),
      );
      await open(t, 'Lin');
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('加载失败 · 重试'),
      );
      expect(t.takeAnnouncements(), isEmpty);
      await press(t, LogicalKeyboardKey.enter);
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('Lin, 已选中, 第1项，共3项'),
      );
      await press(t, LogicalKeyboardKey.arrowDown);
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('已跳过不可用选项 Inactive, Zhang, 第3项，共3项'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 a disabled tail can be heard but cannot be committed',
    (t) async {
      final selections = <Person?>[];
      await t.pumpWidget(
        host(
          select(
            load: (_) => [lin, inactive],
            strings: WbStrings.english.copyWith(
              skippedUnavailable: 'Skipped',
              optionPosition: (i, n) => 'item $i of $n',
            ),
            change: selections.add,
          ),
        ),
      );
      await open(t);
      await press(t, LogicalKeyboardKey.arrowDown);
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('Skipped Inactive, Lin, item 1 of 2'),
      );
      await press(t, LogicalKeyboardKey.enter);
      expect(selections, [lin]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 delayed results speak only while this popup still owns focus',
    (t) async {
      var response = Completer<List<Person>>();
      await t.pumpWidget(host(select(load: (_) => response.future)));
      await open(t);
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('Loading'),
      );
      response.complete(people);
      await t.pumpAndSettle();
      expect(
        t.getSemantics(search).getSemanticsData().label,
        contains('Lin, 1 of 3'),
      );
      response = Completer<List<Person>>();
      await t.enterText(search, 'Z');
      await t.pump();
      await press(t, LogicalKeyboardKey.escape);
      response.complete([zhang]);
      await t.pumpAndSettle();
      expect(search, findsNothing);
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Controller closes a pending search, releases its target and pages over disabled items',
    (t) async {
      final pending = Completer<List<int>>();
      final control = WbSelectController();
      int? picked;
      var calls = 0;
      await t.pumpWidget(
        host(
          SizedBox(
            width: 260,
            child: WbSelect<int, int>(
              controller: control,
              label: 'Number',
              value: null,
              idOf: (v) => v,
              labelOf: (v) => 'Number $v',
              isOptionEnabled: (v) => v.isEven && v < 18,
              onChanged: (v) => picked = v,
              loadOptions: (_) =>
                  ++calls == 1 ? pending.future : List.generate(24, (i) => i),
            ),
          ),
        ),
      );
      control.open();
      await t.pump();
      expect(control.isOpen, isTrue);
      control.close();
      await t.pumpAndSettle();
      expect(control.isOpen, isFalse);
      control.open();
      await t.pumpAndSettle();
      pending.complete([100]);
      await t.pumpAndSettle();
      for (var i = 0; i < 8; i++) {
        await press(t, LogicalKeyboardKey.pageDown);
      }
      await press(t, LogicalKeyboardKey.enter);
      expect(picked, 16);
      expect(control.isOpen, isFalse);
      await t.pumpWidget(const SizedBox.shrink());
      control.open();
      control.close();
      expect(control.isOpen, isFalse);
    },
  );

  testWidgets('Regains a highlight when permissions change on an open list', (
    t,
  ) async {
    var allow = false;
    String? choice;
    Widget field() => host(
      WbSelect<String, String>(
        label: 'Owner',
        value: null,
        idOf: (v) => v,
        labelOf: (v) => v,
        loadOptions: (_) => ['Available'],
        isOptionEnabled: (_) => allow,
        onChanged: (v) => choice = v,
      ),
    );
    await t.pumpWidget(field());
    await open(t);
    await press(t, LogicalKeyboardKey.enter);
    expect(choice, isNull);
    allow = true;
    await t.pumpWidget(field());
    await press(t, LogicalKeyboardKey.enter);
    expect(choice, 'Available');
  });

  testWidgets('X04 works in WidgetsApp without Material, theme or icon fonts', (
    t,
  ) async {
    final changes = <Person?>[];
    await t.pumpWidget(
      WidgetsApp(
        color: const Color(0xff245bd6),
        home: Center(child: select(change: changes.add)),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
        ),
      ),
    );
    await open(t);
    await press(t, LogicalKeyboardKey.enter);
    expect(changes, [lin]);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'switching resources invalidates a pending search and its debounce',
    (t) async {
      final first = Completer<List<Person>>();
      final calls = <String>[];
      await t.pumpWidget(
        host(
          select(
            key: const ValueKey('file-a'),
            load: (q) {
              calls.add(q);
              return first.future;
            },
            debounce: const Duration(milliseconds: 200),
          ),
        ),
      );
      await open(t);
      await t.enterText(search, 'Li');
      await t.pumpWidget(
        host(select(key: const ValueKey('file-b'), value: zhang)),
      );
      first.completeError(StateError('old data source'));
      await t.pump(const Duration(milliseconds: 400));
      expect(calls, ['']);
      expect(search, findsNothing);
      expect(find.text('Zhang'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'S01 controlled value, same ID, explicit clear and disabled rows',
    (t) async {
      final changed = <Person?>[];
      await t.pumpWidget(
        host(select(value: (id: 1, name: 'Updated'), change: changed.add)),
      );
      await open(t, 'Updated');
      await t.tap(find.text('Inactive'));
      await t.pumpAndSettle();
      expect(search, findsOneWidget);
      await t.tap(find.text('Lin'));
      await t.pumpAndSettle();
      expect(changed, isEmpty);
      expect(find.text('Updated'), findsOneWidget);
      await open(t, 'Updated');
      await t.tap(find.text('Zhang'));
      await t.pumpAndSettle();
      expect(changed, [zhang]);
      expect(find.text('Updated'), findsOneWidget);
      await press(t, LogicalKeyboardKey.delete);
      expect(changed, [zhang, null]);
    },
  );

  testWidgets(
    'S01 disabling while open closes, readonly keeps borrowed focus',
    (t) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await t.pumpWidget(host(select(focus: node)));
      await open(t);
      await t.pumpWidget(host(select(focus: node, enabled: false)));
      await t.pumpAndSettle();
      expect(search, findsNothing);
      expect(node.canRequestFocus, isFalse);
      await t.pumpWidget(host(select(focus: node, readOnly: true)));
      node.requestFocus();
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.enter);
      expect(node.hasFocus, isTrue);
      expect(search, findsNothing);
      await t.pumpWidget(const SizedBox());
      expect(() => node.addListener(() {}), returnsNormally);
    },
  );

  testWidgets(
    'S02 invalidates before debounce, ignores stale errors and late results',
    (t) async {
      final pending = <String, Completer<List<Person>>>{};
      await t.pumpWidget(
        host(
          select(
            debounce: const Duration(milliseconds: 200),
            load: (q) => (pending[q] = Completer<List<Person>>()).future,
          ),
        ),
      );
      await open(t);
      await t.enterText(search, 'a');
      pending['']!.complete(people);
      await t.pump(const Duration(milliseconds: 120));
      expect(find.text('Lin'), findsNothing);
      expect(pending.containsKey('a'), isFalse);
      await t.pump(const Duration(milliseconds: 100));
      await t.enterText(search, 'b');
      await t.pump(const Duration(milliseconds: 210));
      pending['b']!.complete([zhang]);
      await t.pumpAndSettle();
      pending['a']!.completeError(StateError('old'));
      await t.pumpAndSettle();
      expect(find.text('Zhang'), findsOneWidget);
      await t.enterText(search, 'c');
      await t.pump(const Duration(milliseconds: 210));
      await press(t, LogicalKeyboardKey.escape);
      await open(t);
      pending['c']!.complete([lin]);
      await t.pumpAndSettle();
      expect(find.text('Lin'), findsNothing);
      await t.pumpWidget(const SizedBox());
      pending['']!.complete([lin]);
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('S03 IME composing and commit action never select an option', (
    t,
  ) async {
    final queries = <String>[];
    final changed = <Person?>[];
    await t.pumpWidget(
      host(
        select(
          load: (q) {
            queries.add(q);
            return people;
          },
          change: changed.add,
        ),
      ),
    );
    await open(t);
    t.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'zhang',
        composing: TextRange(start: 0, end: 5),
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await t.pump();
    await press(t, LogicalKeyboardKey.enter);
    expect(queries, ['']);
    expect(changed, isEmpty);
    t.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '张',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(queries, ['', '张']);
    expect(changed, isEmpty);
    await press(t, LogicalKeyboardKey.enter);
    expect(changed, [lin]);
  });

  testWidgets(
    'S04 skips disabled and returns entry focus after confirm or Escape',
    (t) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final changed = <Person?>[];
      await t.pumpWidget(host(select(focus: focus, change: changed.add)));
      focus.requestFocus();
      await t.pump();
      await press(t, LogicalKeyboardKey.space);
      await press(t, LogicalKeyboardKey.arrowDown);
      await press(t, LogicalKeyboardKey.enter);
      expect(changed, [zhang]);
      expect(focus.hasPrimaryFocus, isTrue);
      await press(t, LogicalKeyboardKey.enter);
      await press(t, LogicalKeyboardKey.escape);
      expect(changed, [zhang]);
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets(
    'S04 Tab traverses from the entry and outside taps preserve external focus',
    (t) async {
      final before = FocusNode(), after = FocusNode();
      addTearDown(before.dispose);
      addTearDown(after.dispose);
      await t.pumpWidget(
        host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                focusNode: before,
                onPressed: before.requestFocus,
                child: const Text('Before'),
              ),
              select(),
              TextButton(
                focusNode: after,
                onPressed: after.requestFocus,
                child: const Text('After'),
              ),
            ],
          ),
        ),
      );
      await open(t);
      await press(t, LogicalKeyboardKey.tab);
      expect(after.hasPrimaryFocus, isTrue);
      await open(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(t, LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(before.hasPrimaryFocus, isTrue);
      await open(t);
      await t.tap(find.text('Before'));
      await t.pumpAndSettle();
      expect(search, findsNothing);
      expect(before.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets(
    'S05 an open popup follows all four corners across resize and DPI changes',
    (t) async {
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final corner in const [
        Alignment.topLeft,
        Alignment.topRight,
        Alignment.bottomLeft,
        Alignment.bottomRight,
      ]) {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(800, 600);
        await t.pumpWidget(host(select(), alignment: corner));
        await open(t);
        final editor = t.widget<EditableText>(search);
        final option = find.text('Zhang');
        void checkBounds() {
          final bounds =
              Offset.zero & (t.view.physicalSize / t.view.devicePixelRatio);
          final anchor = t.getRect(find.text('Select an option'));
          final row = t.getRect(option);
          for (final target in [search, option]) {
            final rect = t.getRect(target);
            expect(rect.intersect(bounds), rect);
            expect(target.hitTestable(), findsOneWidget);
          }
          if (corner.y > 0) {
            expect(row.bottom, lessThan(anchor.top));
          } else {
            expect(row.top, greaterThan(anchor.bottom));
          }
          expect(editor.focusNode.hasPrimaryFocus, isTrue);
        }

        checkBounds();
        await t.enterText(search, 'Zh');
        await t.pumpAndSettle();
        for (final ratio in [1.5, 2.0, 1.0]) {
          t.view.physicalSize = const Size(560, 640);
          t.view.devicePixelRatio = ratio;
          await t.pumpAndSettle();
          checkBounds();
          expect(t.widget<EditableText>(search).controller, editor.controller);
          expect(editor.controller.text, 'Zh');
        }
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
        expect(search, findsNothing);
        expect(t.takeException(), isNull);
      }
    },
  );

  testWidgets('S06 localized empty, error, retry and no duplicate selection', (
    t,
  ) async {
    var calls = 0;
    final changed = <Person?>[];
    await t.pumpWidget(
      host(
        select(
          strings: WbStrings.chinese.copyWith(placeholder: '指派'),
          load: (q) {
            if (q.isEmpty) return [];
            if (calls++ == 0) throw Exception('offline');
            return [zhang];
          },
          change: changed.add,
        ),
      ),
    );
    await open(t, '指派');
    expect(find.text('没有匹配的结果'), findsOneWidget);
    await press(t, LogicalKeyboardKey.enter);
    expect(changed, isEmpty);
    await t.enterText(search, 'zz');
    await t.pumpAndSettle();
    expect(find.textContaining('重试'), findsOneWidget);
    await t.tap(find.textContaining('重试'));
    await t.pumpAndSettle();
    expect(t.widget<EditableText>(search).controller.text, 'zz');
    await press(t, LogicalKeyboardKey.enter);
    expect(changed, [zhang]);
  });

  testWidgets(
    'S05 scrolling the anchor outside a nested viewport closes popup',
    (t) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await t.pumpWidget(
        host(
          SizedBox(
            width: 320,
            height: 140,
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(children: [select(), const SizedBox(height: 850)]),
            ),
          ),
        ),
      );
      await open(t);
      scroll.jumpTo(160);
      await t.pumpAndSettle();
      expect(search, findsNothing);
    },
  );

  testWidgets('late selection stays in view during keyboard navigation', (
    t,
  ) async {
    final items = List.generate(100, (i) => (id: 1000 + i, name: 'User $i'));
    await t.pumpWidget(host(select(value: items.last, load: (_) => items)));
    await open(t, 'User 99');
    expect(find.text('User 99').hitTestable(), findsNWidgets(2));
    for (var i = 0; i < 9; i++) {
      await press(t, LogicalKeyboardKey.arrowUp);
    }
    expect(find.text('User 90').hitTestable(), findsOneWidget);
    expect(find.text('User 10'), findsNothing);
  });

  testWidgets(
    'X02 density precedence, dark theme, reduced motion and large text',
    (t) async {
      final data = WbThemeData.dark.copyWith(density: WbDensity.compact);
      Widget themed(WbDensity? density, {double scale = 1}) => host(
        MediaQuery(
          data: MediaQueryData(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: WbTheme(
            data: data,
            child: select(density: density),
          ),
        ),
      );
      final surface = find.descendant(
        of: find.byType(WbSelect<Person, int>),
        matching: find.byType(AnimatedContainer),
      );
      await t.pumpWidget(themed(null));
      expect(t.getSize(surface).height, 30);
      final container = t.widget<AnimatedContainer>(surface);
      expect(container.duration, Duration.zero);
      expect(
        (container.decoration! as BoxDecoration).color,
        WbColors.dark.surface,
      );
      await t.pumpWidget(themed(WbDensity.comfortable));
      expect(t.getSize(surface).height, 38);
      await t.pumpWidget(themed(null, scale: 2));
      expect(t.getSize(surface).height, greaterThan(38));
      await open(t);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'X03 Windows uses one channel for keyboard changes and names the trigger',
    (t) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await t.pumpWidget(host(select(focus: node, value: lin)));
      await open(t, 'Lin');
      final status = t.getSemantics(search);
      final editor = t.state<EditableTextState>(search);
      expect(
        status.getSemanticsData().label,
        'Lin, Selected, 1 of 3, Search Owner',
      );
      expect(status.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
      await press(t, LogicalKeyboardKey.arrowDown);
      final next = t.getSemantics(search);
      expect(next.id, isNot(status.id));
      expect(t.state<EditableTextState>(search), same(editor));
      expect(
        next.getSemanticsData().label,
        'Skipped unavailable Inactive, Zhang, 3 of 3, Search Owner',
      );
      expect(t.takeAnnouncements(), isEmpty);
      expect(
        t
            .getSemantics(search)
            .getSemanticsData()
            .flagsCollection
            .isFocused
            .name,
        'isTrue',
      );
      await press(t, LogicalKeyboardKey.escape);
      final entry = t
          .getSemantics(find.bySemanticsLabel('Owner'))
          .getSemanticsData();
      expect(entry.value, 'Lin');
      expect(entry.flagsCollection.isFocused.name, 'isTrue');
      expect(entry.flagsCollection.isButton, isTrue);
      expect(node.hasPrimaryFocus, isTrue);
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 semantics expose values, disabled options and an actionable clear',
    (t) async {
      final changes = <Person?>[];
      await t.pumpWidget(host(select(value: lin, change: changes.add)));
      final clear = find.bySemanticsLabel('Clear selection');
      expect(clear, findsOneWidget);
      await t.tap(clear);
      await t.pumpAndSettle();
      expect(changes, [null]);
      await open(t, 'Lin');
      final field = t.getSemantics(search).getSemanticsData();
      expect(field.flagsCollection.isEnabled.name, 'isTrue');
      expect(field.flagsCollection.isFocused.name, 'isTrue');
      final disabled = t.getSemantics(find.bySemanticsLabel('Inactive'));
      expect(
        disabled.getSemanticsData().flagsCollection.isEnabled.name,
        'isFalse',
      );
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    },
  );

  testWidgets(
    'rejects duplicate keys instead of selecting an ambiguous value',
    (t) async {
      await t.pumpWidget(host(select(load: (_) => [lin, lin])));
      await open(t);
      expect(find.textContaining('Retry'), findsOneWidget);
      expect(find.text('Lin'), findsNothing);
      final data = t.getSemantics(search).getSemanticsData();
      expect(data.label, contains('Could not load options · Retry'));
    },
  );
}
