import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

class Fixture {
  final focus = FocusNode();
  final after = FocusNode();
  final selections = <String>[];
  final expansions = <Set<String>>[];
  final failures = <(String?, Object)>[];
  final calls = <String>[];
  final states = <String, WbTreeNodeState>{};
  List<String> roots = const ['d1', 'd2', 'end'];
  Set<String> open = const {};
  String? selected;
  bool enabled = true;
  bool controlled = true;
  bool custom = false;
  int builds = 0;
  Key? key;
  WbStrings? strings;
  String Function(String) label = (s) => s;
  FutureOr<List<String>> Function(String) load = (id) => switch (id) {
    'd1' => ['one', 'd3'],
    'd3' => ['deep'],
    _ => ['two'],
  };
  late StateSetter update;

  Widget tree() => WbTree<String, String>(
    key: key,
    label: 'Files',
    focusNode: focus,
    enabled: enabled,
    roots: roots,
    selectedId: selected,
    expandedIds: open,
    strings: strings,
    idOf: (item) => item,
    hasChildren: (item) => item.startsWith('d') && item != 'deep',
    labelOf: label,
    nodeBuilder: custom
        ? (_, item, state) {
            builds++;
            states[item] = state;
            return Text(label(item), key: ValueKey(item));
          }
        : null,
    loadChildren: (id) {
      calls.add(id);
      return load(id);
    },
    onSelected: (id) {
      selections.add(id);
      if (controlled) update(() => selected = id);
    },
    onExpandedChanged: (ids) {
      expansions.add(ids);
      if (controlled) update(() => open = ids);
    },
    onLoadError: (id, error, stack) => failures.add((id, error)),
  );

  Future<void> mount(WidgetTester t, {double scale = 1}) async {
    addTearDown(focus.dispose);
    addTearDown(after.dispose);
    await t.pumpWidget(
      WidgetsApp(
        color: const Color(0xff245bd6),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery.withClampedTextScaling(
                minScaleFactor: scale,
                maxScaleFactor: scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 240, height: 260, child: tree()),
                    Focus(focusNode: after, child: const Text('Next')),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> rebuild(WidgetTester t) async {
    update(() {});
    await t.pumpAndSettle();
  }
}

Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

Future<void> click(WidgetTester t, String text) async {
  await t.tapAt(t.getCenter(find.text(text)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'X03 Windows reads applied expansion and ignores refused proposals',
    (t) async {
      final f = Fixture()
        ..controlled = false
        ..custom = true
        ..strings = WbStrings.chinese.copyWith(collapsed: '折叠');
      await f.mount(t);
      f.focus.requestFocus();
      await t.pumpAndSettle();
      final initial = t.getSemantics(find.bySemanticsLabel('d1, 折叠')).id;
      final child = t.element(find.byKey(const ValueKey('d1')));
      await press(t, LogicalKeyboardKey.arrowRight);
      expect(t.getSemantics(find.bySemanticsLabel('d1, 折叠')).id, initial);
      expect(t.takeAnnouncements(), isEmpty);
      f.controlled = true;
      await press(t, LogicalKeyboardKey.arrowRight);
      final expanded = t.getSemantics(find.bySemanticsLabel('d1, 已展开'));
      expect(expanded.id, isNot(initial));
      expect(
        expanded.getSemanticsData().flagsCollection.isFocused.name,
        'isTrue',
      );
      expect(t.element(find.byKey(const ValueKey('d1'))), same(child));
      await press(t, LogicalKeyboardKey.arrowLeft);
      expect(
        t.getSemantics(find.bySemanticsLabel('d1, 折叠')).id,
        isNot(expanded.id),
      );
      await press(t, LogicalKeyboardKey.arrowRight);
      await press(t, LogicalKeyboardKey.arrowDown);
      await press(t, LogicalKeyboardKey.enter);
      expect(find.bySemanticsLabel('one, 已选中'), findsOneWidget);
      expect(t.takeAnnouncements(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 Windows reads loading, failure, retry and the empty directory',
    (t) async {
      final slow = Completer<List<String>>();
      var calls = 0;
      final f = Fixture()..load = (_) => ++calls == 1 ? slow.future : [];
      await f.mount(t);
      f.focus.requestFocus();
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.arrowRight);
      await t.pump(const Duration(milliseconds: 400));
      expect(find.bySemanticsLabel('d1, Expanded, Loading…'), findsOneWidget);
      slow.completeError(StateError('offline'));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel('d1, Expanded, Load failed · Retry'),
        findsOneWidget,
      );
      await press(t, LogicalKeyboardKey.enter);
      expect(
        find.bySemanticsLabel('d1, Expanded, Empty folder'),
        findsOneWidget,
      );
      expect(calls, 2);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'X03 background trees never speak delayed loading or failure',
    (t) async {
      final slow = Completer<List<String>>();
      final f = Fixture()..load = (_) => slow.future;
      await f.mount(t);
      f.focus.requestFocus();
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.arrowRight);
      f.after.requestFocus();
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 500));
      slow.completeError(StateError('offline'));
      await t.pumpAndSettle();
      expect(t.takeAnnouncements(), isEmpty);
      final message = t.getSemantics(
        find.bySemanticsLabel('d1, Expanded, Load failed · Retry'),
      );
      expect(
        message.getSemanticsData().flagsCollection.isFocused.name,
        'isFalse',
      );
      expect(f.after.hasPrimaryFocus, isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'A removed and reinserted folder rejects late children even when IDs match',
    (t) async {
      final old = Completer<List<String>>(), fresh = Completer<List<String>>();
      var loads = 0;
      final f = Fixture()
        ..roots = ['d1']
        ..open = {'d1'}
        ..load = (_) => ++loads == 1 ? old.future : fresh.future;
      await f.mount(t);
      f.roots = [];
      await f.rebuild(t);
      f.roots = ['d1'];
      await f.rebuild(t);
      fresh.complete(['new']);
      await t.pumpAndSettle();
      old.complete(['old']);
      await t.pumpAndSettle();
      expect(loads, 2);
      expect(find.text('old'), findsNothing);
      expect(find.text('new'), findsOneWidget);
      expect(f.failures, isEmpty);
    },
  );

  testWidgets(
    'Page navigation moves a viewport and never selects before confirmation',
    (t) async {
      final f = Fixture()..roots = List.generate(120, (i) => 'file $i');
      await f.mount(t);
      f.focus.requestFocus();
      await t.pumpAndSettle();
      await press(t, LogicalKeyboardKey.pageDown);
      expect(f.selections, isEmpty);
      await press(t, LogicalKeyboardKey.enter);
      expect(f.selections.single, 'file 5');
      await press(t, LogicalKeyboardKey.pageUp);
      await press(t, LogicalKeyboardKey.enter);
      expect(f.selections.last, 'file 0');
      await press(t, LogicalKeyboardKey.end);
      await press(t, LogicalKeyboardKey.pageDown);
      await press(t, LogicalKeyboardKey.enter);
      expect(f.selections.last, 'file 119');
    },
  );

  testWidgets('T01 one tab stop, keyboard cursor, independent selection', (
    t,
  ) async {
    final f = Fixture()..custom = true;
    await f.mount(t);
    await press(t, LogicalKeyboardKey.tab);
    expect(f.focus.hasPrimaryFocus, isTrue);
    expect(f.states['d1']!.active, isTrue);
    await press(t, LogicalKeyboardKey.arrowRight);
    expect(f.open, {'d1'});
    expect(f.states['d1']!.expanded, isTrue);
    await press(t, LogicalKeyboardKey.arrowRight);
    expect(f.states['one']!.active, isTrue);
    expect(f.selections, isEmpty);
    await press(t, LogicalKeyboardKey.enter);
    await press(t, LogicalKeyboardKey.space);
    expect(f.selections, ['one']);
    await press(t, LogicalKeyboardKey.arrowLeft);
    await press(t, LogicalKeyboardKey.arrowLeft);
    expect(f.open, isEmpty);
    await press(t, LogicalKeyboardKey.end);
    expect(f.states['end']!.active, isTrue);
    await press(t, LogicalKeyboardKey.arrowUp);
    expect(f.states['d2']!.active, isTrue);
    await press(t, LogicalKeyboardKey.home);
    expect(f.states['d1']!.active, isTrue);
    expect(f.selected, 'one');
    await press(t, LogicalKeyboardKey.tab);
    expect(f.after.hasPrimaryFocus, isTrue);
  });

  testWidgets('T02 external collapse, restore, delete and same-ID labels', (
    t,
  ) async {
    final f = Fixture()
      ..custom = true
      ..open = {'d1', 'd3'}
      ..selected = 'deep'
      ..label = (s) => s == 'one' || s == 'deep' ? 'Same' : s;
    await f.mount(t);
    expect(find.text('Same'), findsNWidgets(2));
    f.focus.requestFocus();
    await t.pumpAndSettle();
    expect(f.states['deep']!.active, isTrue);
    expect(f.states['deep']!.depth, 2);
    f.open = {'d3'};
    await f.rebuild(t);
    expect(f.states['d1']!.active, isTrue);
    expect(find.text('Same'), findsNothing);
    await press(t, LogicalKeyboardKey.enter);
    expect(f.states['deep']!.selected, isTrue);
    expect(f.calls, ['d1', 'd3']);
    f.roots = ['d2', 'end'];
    f.selected = null;
    await f.rebuild(t);
    expect(f.states['d2']!.active, isTrue);
    expect(f.selections, isEmpty);
  });

  testWidgets('host can decline expansion or selection, disabled skips Tab', (
    t,
  ) async {
    final f = Fixture()..controlled = false;
    await f.mount(t);
    await click(t, 'd1');
    expect(f.open, isEmpty);
    expect(f.calls, isEmpty);
    expect(() => f.expansions.single.add('no'), throwsUnsupportedError);
    await click(t, 'end');
    expect(f.selected, isNull);
    expect(f.selections, ['end']);
    f.enabled = false;
    await f.rebuild(t);
    await click(t, 'end');
    expect(f.selections, ['end']);
    expect(f.focus.canRequestFocus, isFalse);
    await t.pumpWidget(const SizedBox());
    expect(() => f.focus.addListener(() {}), returnsNormally);
  });

  testWidgets(
    'T03 independent branches deduplicate, retry and cache while folded',
    (t) async {
      final a = Completer<List<String>>();
      final b = Completer<List<String>>();
      final retry = Completer<List<String>>();
      final f = Fixture()
        ..load = (id) => id == 'd2'
            ? b.future
            : a.isCompleted
            ? retry.future
            : a.future;
      await f.mount(t);
      await click(t, 'd1');
      await click(t, 'd1');
      await click(t, 'd1');
      await click(t, 'd2');
      expect(f.calls, ['d1', 'd2']);
      expect(find.text('Loading…'), findsNWidgets(2));
      a.completeError(StateError('offline'));
      b.complete(['two']);
      await t.pumpAndSettle();
      expect(find.text('two'), findsOneWidget);
      expect(f.failures.single.$1, 'd1');
      await click(t, 'Load failed · Retry');
      await press(t, LogicalKeyboardKey.arrowLeft);
      await click(t, 'two');
      retry.complete(['one']);
      await t.pumpAndSettle();
      expect(f.open, {'d2'});
      expect(find.text('one'), findsNothing);
      expect(f.selected, 'two');
      await click(t, 'd1');
      expect(find.text('one'), findsOneWidget);
      expect(f.calls, ['d1', 'd2', 'd1']);
    },
  );

  testWidgets('T04 removal, key changes and disposal reject stale responses', (
    t,
  ) async {
    final stale = List.generate(3, (_) => Completer<List<String>>());
    var round = 0;
    final f = Fixture()
      ..open = {'d1'}
      ..load = (_) => stale[round++].future;
    await f.mount(t);
    f.roots = ['end'];
    await f.rebuild(t);
    f.roots = ['d1'];
    await f.rebuild(t);
    stale[0].complete(['stale']);
    await t.pumpAndSettle();
    expect(find.text('stale'), findsNothing);
    f.key = const ValueKey('project2');
    await f.rebuild(t);
    stale[1].completeError(StateError('old'));
    await t.pumpAndSettle();
    expect(f.failures, isEmpty);
    expect(find.text('Loading…'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    stale[2].complete(['late']);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('T04 invalid roots and branches, cycle isolation, atomic retry', (
    t,
  ) async {
    final f = Fixture()..roots = ['a', 'a'];
    await f.mount(t);
    expect(find.text('Invalid tree data'), findsOneWidget);
    expect(f.failures.single.$1, isNull);
    f.roots = ['d1', 'd2'];
    f.open = {'d1', 'd2'};
    f.load = (s) => s == 'd1' ? ['one', 'one'] : ['d2'];
    await f.rebuild(t);
    expect(f.failures.length, 3);
    expect(find.text('Load failed · Retry'), findsNWidgets(2));
    expect(find.text('one'), findsNothing);
    f.load = (_) => ['one'];
    f.focus.requestFocus();
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.enter);
    expect(find.text('one'), findsOneWidget);
    await press(t, LogicalKeyboardKey.arrowLeft);
    await press(t, LogicalKeyboardKey.end);
    await press(t, LogicalKeyboardKey.enter);
    expect(f.failures.last.$1, 'd2');
    expect(f.failures.length, 4);
  });

  testWidgets('X03 / X04 localized and accessible empty tree and directory', (
    t,
  ) async {
    final f = Fixture()
      ..roots = []
      ..strings = WbStrings.chinese;
    await f.mount(t, scale: 2);
    expect(find.text('暂无节点'), findsOneWidget);
    await press(t, LogicalKeyboardKey.tab);
    await press(t, LogicalKeyboardKey.tab);
    expect(f.after.hasPrimaryFocus, isTrue);
    f.roots = ['d1', 'end'];
    f.load = (_) => [];
    await f.rebuild(t);
    await click(t, 'd1');
    expect(find.text('空目录'), findsOneWidget);
    expect(
      t.getSemantics(find.bySemanticsLabel('d1')),
      isSemantics(
        label: 'd1',
        hasExpandedState: true,
        isExpanded: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        isFocused: true,
        hasTapAction: true,
      ),
    );
    await press(t, LogicalKeyboardKey.arrowDown);
    await press(t, LogicalKeyboardKey.space);
    expect(f.selections, ['end']);
    expect(t.takeException(), isNull);
  });

  testWidgets('P01 100 × 100 nodes, build only viewport and cache rows', (
    t,
  ) async {
    final folders = List.generate(100, (i) => 'd$i');
    final f = Fixture()
      ..custom = true
      ..roots = folders
      ..open = folders.toSet()
      ..load = (id) => List.generate(99, (i) => 'f$id-$i');
    await f.mount(t);
    expect(f.calls.length, 100);
    final before = f.builds;
    expect(before, lessThan(100));
    f.focus.requestFocus();
    await t.pumpAndSettle();
    await press(t, LogicalKeyboardKey.end);
    expect(find.text('fd99-98'), findsOneWidget);
    expect(
      t
          .getRect(find.byType(Scrollable))
          .contains(t.getCenter(find.text('fd99-98'))),
      isTrue,
    );
    await press(t, LogicalKeyboardKey.enter);
    expect(f.selections, ['fd99-98']);
    await press(t, LogicalKeyboardKey.home);
    expect(find.text('d0'), findsOneWidget);
    expect(f.builds - before, lessThan(180));
    expect(f.calls.length, 100);
  });
}
