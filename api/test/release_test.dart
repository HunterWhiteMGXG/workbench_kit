import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Directionality(
            textDirection: direction,
            child: SizedBox(width: 510, height: 320, child: child),
          ),
        ),
      ),
    );

Future<void> key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Divider at a constrained minimum retains the preferred ratio', (
    t,
  ) async {
    final changes = <double>[];
    await t.pumpWidget(
      host(
        WbSplitView(
          ratio: .04,
          minFirst: 100,
          minSecond: 90,
          first: const SizedBox(),
          second: const SizedBox(),
          onChanged: changes.add,
        ),
      ),
    );
    final handle = find.bySemanticsLabel('Resize panels');
    await t.tap(handle);
    await t.pumpAndSettle();
    await key(t, LogicalKeyboardKey.arrowLeft);
    expect(changes, isEmpty);
    await key(t, LogicalKeyboardKey.arrowRight);
    expect(changes, [116 / 500]);
  });

  testWidgets(
    'Dock shows which active panel moves and excludes hidden editors from focus',
    (t) async {
      final first = FocusNode(), hidden = FocusNode();
      addTearDown(first.dispose);
      addTearDown(hidden.dispose);
      var layout = WbDockState(first: ['a', 'b'], second: ['c']);
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, setState) => WbDockLayout(
              panels: [
                WbDockPanel(
                  id: 'a',
                  label: 'A',
                  child: Focus(focusNode: first, child: const Text('One')),
                ),
                WbDockPanel(
                  id: 'b',
                  label: 'B',
                  child: Focus(focusNode: hidden, child: const Text('Two')),
                ),
                const WbDockPanel(id: 'c', label: 'C', child: SizedBox()),
              ],
              layout: layout,
              onChanged: (next) => setState(() => layout = next),
            ),
          ),
        ),
      );
      expect(hidden.canRequestFocus, isFalse);
      await t.tap(find.text('B'));
      await t.pumpAndSettle();
      expect(first.canRequestFocus, isFalse);
      expect(hidden.canRequestFocus, isTrue);
      await t.tap(find.bySemanticsLabel('Move to other pane · B'));
      await t.pumpAndSettle();
      expect(layout.second, ['c', 'b']);
      expect(layout.activeSecond, 'b');
      expect(hidden.canRequestFocus, isTrue);
    },
  );

  testWidgets(
    'A new property record never inherits a composition from the last editor',
    (t) async {
      const field = WbField(id: 'name', initialValue: '');
      final a = WbFormController([field]), b = WbFormController([field]);
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      Widget grid(WbFormController form) => host(
        WbPropertyGrid(
          controller: form,
          properties: [
            WbProperty<String>(
              field: field,
              label: 'Name',
              group: 'Main',
              editor: (_, _, _) => WbFormTextField(
                controller: form,
                field: field,
                label: 'Name',
                showLabel: false,
              ),
            ),
          ],
        ),
      );
      await t.pumpWidget(grid(a));
      await t.showKeyboard(find.byType(EditableText));
      t.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'zhang',
          composing: TextRange(start: 0, end: 5),
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('zhang'), findsOneWidget);
      await t.pumpWidget(grid(b));
      await t.pumpAndSettle();
      expect(find.text('zhang'), findsNothing);
      expect(a.dirty || b.dirty, isFalse);
    },
  );

  test(
    'Customized localizations retain the language of accessible actions',
    () {
      final strings = WbStrings.chinese.copyWith(search: '查找');
      expect(
        [strings.movePanel, strings.selected, strings.unavailable],
        ['移至另一栏', '已选中', '不可用'],
      );
    },
  );

  testWidgets('RTL split tracks the physical arrow and pointer direction', (
    t,
  ) async {
    var ratio = .5;
    const a = ValueKey('a');
    await t.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, set) => WbSplitView(
            first: const SizedBox(key: a),
            second: const SizedBox(),
            ratio: ratio,
            onChanged: (v) => set(() => ratio = v),
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    final center = t.getCenter(find.byType(WbSplitView));
    expect(t.getCenter(find.byKey(a)).dx, greaterThan(center.dx));
    await t.dragFrom(center, const Offset(-85, 0));
    await t.pumpAndSettle();
    final after = ratio;
    expect(after, greaterThan(.5));
    await key(t, LogicalKeyboardKey.arrowRight);
    expect(ratio, closeTo(after - 16 / 500, .001));
  });

  test('Restoring a stale dock layout never hides all remaining tabs', () {
    final saved = WbDockState(
      first: ['a'],
      second: ['b', 'c'],
      collapsed: WbSplitSide.second,
    );
    expect(saved.activate('b').collapsed, isNull);
    expect(saved.activate('a').collapsed, WbSplitSide.second);
    final restored = WbDockState.restore(saved.toJson(), ['b', 'c', 'd']);
    expect(restored.second, ['b', 'c', 'd']);
    expect(restored.collapsed, isNull);
    expect(restored.activeSecond, 'b');
    expect(WbDockState.restore({'version': 5}, ['x']).first, ['x']);
  });

  testWidgets(
    'Keyboard menu returns to the parent item and skips disabled commands at the end',
    (t) async {
      final calls = <String>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await t.pumpWidget(
        host(
          WbCommandScope(
            commands: [
              for (final id in ['top', 'child', 'locked'])
                WbCommand(
                  id: id,
                  label: id,
                  disabledReason: () => id == 'locked' ? 'No' : null,
                  run: () => calls.add(id),
                ),
            ],
            child: WbContextMenu(
              items: const [
                WbMenuItem.command('top'),
                WbMenuItem.submenu('Sub', [WbMenuItem.command('child')]),
                WbMenuItem.command('locked'),
              ],
              child: Focus(
                focusNode: focus,
                autofocus: true,
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await key(t, LogicalKeyboardKey.contextMenu);
      await key(t, LogicalKeyboardKey.end);
      await key(t, LogicalKeyboardKey.arrowRight);
      expect(find.text('child'), findsOneWidget);
      await key(t, LogicalKeyboardKey.arrowLeft);
      await key(t, LogicalKeyboardKey.enter);
      expect(calls, isEmpty);
      await key(t, LogicalKeyboardKey.enter);
      expect(calls, ['child']);
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('Command palette scrolls by page, filters and invokes once', (
    t,
  ) async {
    final calls = <int>[];
    await t.pumpWidget(
      host(
        WbCommandScope(
          commands: [
            for (var i = 0; i < 70; i++)
              WbCommand(
                id: 'cmd$i',
                label: 'Item $i',
                group: 'Tools',
                run: () => calls.add(i),
                disabledReason: () => i.isOdd ? 'Denied' : null,
              ),
          ],
          child: const Center(child: WbCommandPalette()),
        ),
      ),
    );
    await t.tap(find.text('Search commands'));
    await t.pumpAndSettle();
    await key(t, LogicalKeyboardKey.pageDown);
    await key(t, LogicalKeyboardKey.enter);
    expect(calls.single, isNonZero);
    expect(calls.single.isEven, isTrue);
    await t.tap(find.text('Search commands'));
    await t.pumpAndSettle();
    t.testTextInput.enterText('tools cmd42');
    await t.pumpAndSettle();
    await key(t, LogicalKeyboardKey.enter);
    expect(calls.last, 42);
    expect(calls.length, 2);
  });

  testWidgets('Removing a file explorer dismisses an unfinished rename', (
    t,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await t.pumpWidget(
      host(
        WbFileExplorer<String, String>(
          focusNode: focus,
          label: 'Files',
          roots: const ['a'],
          selectedId: 'a',
          expandedIds: const {},
          loadChildren: (_) => [],
          hasChildren: (_) => false,
          idOf: (v) => v,
          labelOf: (v) => v,
          lookup: (id) => id,
          onSelected: (_) {},
          onExpandedChanged: (_) {},
          onRename: (_, _) =>
              fail('the old project must never receive a write'),
        ),
      ),
    );
    focus.requestFocus();
    await t.pumpAndSettle();
    await key(t, LogicalKeyboardKey.f2);
    expect(find.byType(EditableText), findsOneWidget);
    await t.pumpWidget(host(const Text('Another project')));
    await t.pumpAndSettle();
    expect(find.byType(EditableText), findsNothing);
    expect(find.text('Another project'), findsOneWidget);
  });

  testWidgets('File validation and changing permissions cannot leak a write', (
    t,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var allowed = true;
    final writes = <String>[];
    await t.pumpWidget(
      host(
        WbFileExplorer<String, String>(
          focusNode: focus,
          label: 'Files',
          roots: const ['a'],
          selectedId: 'a',
          expandedIds: const {},
          loadChildren: (_) => [],
          hasChildren: (_) => false,
          idOf: (v) => v,
          labelOf: (v) => v,
          lookup: (id) => id,
          onSelected: (_) {},
          onExpandedChanged: (_) {},
          canModify: (_) => allowed,
          validateName: (_, name) => name.contains('/') ? 'Invalid path' : null,
          onRename: (_, name) => writes.add(name),
        ),
      ),
    );
    focus.requestFocus();
    await t.pumpAndSettle();
    await key(t, LogicalKeyboardKey.f2);
    t.testTextInput.enterText('a/b');
    await key(t, LogicalKeyboardKey.enter);
    expect(find.text('Invalid path'), findsOneWidget);
    allowed = false;
    t.testTextInput.enterText('  edited  ');
    await key(t, LogicalKeyboardKey.enter);
    expect(find.text('Read only'), findsOneWidget);
    expect(writes, isEmpty);
    allowed = true;
    await key(t, LogicalKeyboardKey.enter);
    expect(writes, ['edited']);
  });

  test(
    'Form baseline replacement is atomic, typed and invalidates stale validators',
    () async {
      final pending = Completer<String?>();
      final title = WbField(
        id: 'title',
        initialValue: 'one',
        validate: (_, _) => pending.future,
      );
      const count = WbField<int>(id: 'count', initialValue: 1);
      final form = WbFormController([title, count]);
      addTearDown(form.dispose);
      form.set(title, 'draft');
      final validation = form.validate();
      expect(form.changes, {'title': 'draft'});
      for (final invalid in [
        {'title': 'fail', 'count': 'x'},
        {'count': 9},
        {'count': 1, 'title': 'ok', 'extra': 1},
      ]) {
        expect(() => form.replaceBaseline(invalid), throwsArgumentError);
        expect(form.read(title), 'draft');
      }
      expect(form.replaceBaseline({'title': 'two', 'count': 0}), isTrue);
      pending.complete('old error');
      expect(await validation, isFalse);
      expect(form.hasErrors, isFalse);
      expect(form.changes, isEmpty);
      form.set(count, 2);
      expect(form.changes, {'count': 2});
      form.reset();
      expect(form.read(count), 0);
    },
  );

  test('An incoming record cannot replace an in-flight save', () async {
    const title = WbField(id: 'title', initialValue: 'A');
    final form = WbFormController([title]);
    addTearDown(form.dispose);
    final saving = Completer<void>();
    form.set(title, 'B');
    final request = form.submit((v) => saving.future);
    expect(form.replaceBaseline({'title': 'C'}), isFalse);
    saving.complete();
    expect(await request, isTrue);
    expect(form.read(title), 'B');
    expect(form.dirty, isFalse);
  });

  testWidgets(
    'Properties retain fold state during filtering and reveal hidden errors',
    (t) async {
      final title = WbField(
        id: 'title',
        initialValue: 'A',
        validate: (s, _) => s.isEmpty ? 'Missing' : null,
      );
      final form = WbFormController([title]);
      addTearDown(form.dispose);
      Widget view({String query = '', bool changed = false}) => host(
        WbPropertyGrid(
          controller: form,
          query: query,
          changedOnly: changed,
          properties: [
            WbProperty<String>(
              field: title,
              label: 'Title',
              group: 'Details',
              editor: (_, v, _) => Text('Value-$v'),
            ),
          ],
        ),
      );
      await t.pumpWidget(view());
      await t.tap(find.textContaining('Details'));
      await t.pumpAndSettle();
      form.set(title, '');
      await form.validate();
      await t.pumpAndSettle();
      expect(find.textContaining('Details · Missing'), findsOneWidget);
      await t.pumpWidget(view(query: 'TITLE'));
      expect(find.text('Value-'), findsOneWidget);
      expect(find.text('Missing'), findsOneWidget);
      await t.pumpWidget(view(changed: true));
      expect(find.text('Value-'), findsNothing);
      form.reset();
      await t.pumpAndSettle();
      expect(find.text('No results'), findsOneWidget);
    },
  );

  test(
    'Built-in text colors meet 4.5:1 contrast on their default surfaces',
    () {
      for (final colors in [WbColors.light, WbColors.dark]) {
        for (final bg in [colors.canvas, colors.surface, colors.highlight]) {
          for (final fg in [
            colors.foreground,
            colors.muted,
            colors.accent,
            colors.error,
          ]) {
            final l = [fg.computeLuminance(), bg.computeLuminance()]..sort();
            expect(
              (l.last + .05) / (l.first + .05),
              greaterThanOrEqualTo(4.5),
              reason: '$fg on $bg',
            );
          }
        }
      }
    },
  );
}
