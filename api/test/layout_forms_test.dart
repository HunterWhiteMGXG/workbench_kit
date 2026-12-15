import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets(
    'Split clamps pointer and arrow movement, restores ratio after collapse',
    (t) async {
      double ratio = .5;
      WbSplitSide? folded;
      const left = ValueKey('left');
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, update) => SizedBox(
              width: 510,
              height: 300,
              child: WbSplitView(
                first: const ColoredBox(key: left, color: Colors.blue),
                second: const ColoredBox(color: Colors.green),
                ratio: ratio,
                minFirst: 120,
                minSecond: 150,
                collapsed: folded,
                onChanged: (v) => update(() => ratio = v),
                onCollapsedChanged: (v) => update(() => folded = v),
              ),
            ),
          ),
        ),
      );
      expect(t.getSize(find.byKey(left)).width, 250);
      await t.dragFrom(
        t.getCenter(find.byType(WbSplitView)),
        const Offset(390, 0),
      );
      await t.pumpAndSettle();
      expect(ratio, .7);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(t.getSize(find.byKey(left)).width, 334);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(folded, WbSplitSide.first);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(t.getSize(find.byKey(left)).width, 334);
      await t.sendKeyEvent(LogicalKeyboardKey.home);
      await t.pumpAndSettle();
      expect(t.getSize(find.byKey(left)).width, 120);
    },
  );

  test(
    'Dock recovery removes stale panels, invalid fields, duplicates and unknown versions',
    () {
      final state = WbDockState(
        first: ['a', 'b'],
        second: ['c'],
      ).move('a', WbSplitSide.second, before: 'c');
      expect(state.activeSecond, 'a');
      expect(state.second, ['a', 'c']);
      final json =
          jsonDecode(jsonEncode(state.toJson())) as Map<String, Object?>;
      expect(
        WbDockState.restore(json, ['a', 'b', 'c']).toJson(),
        state.toJson(),
      );
      final result = WbDockState.restore(
        {
          ...json,
          'first': ['a', 'a', 'old'],
          'activeFirst': 15,
          'ratio': 5,
        },
        ['a', 'c', 'new'],
      );
      expect(result.first, ['a']);
      expect(result.second, ['c', 'new']);
      expect(result.ratio, 1);
      expect(WbDockState.restore({'version': 2}, ['a', 'b']).second, ['b']);
      expect(
        () => WbDockState(first: ['a'], second: ['a']),
        throwsArgumentError,
      );
    },
  );

  testWidgets('Moving and dragging dock tabs keeps the edited field state', (
    t,
  ) async {
    var state = WbDockState(first: ['one', 'three'], second: ['two']);
    await t.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, update) => SizedBox(
            width: 780,
            height: 410,
            child: WbDockLayout(
              layout: state,
              onChanged: (v) => update(() => state = v),
              panels: const [
                WbDockPanel(id: 'one', label: 'One', child: TextField()),
                WbDockPanel(id: 'two', label: 'Two', child: Text('Second')),
                WbDockPanel(id: 'three', label: 'Three', child: Text('Third')),
              ],
            ),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'Draft');
    await t.pumpAndSettle();
    await t.tap(find.text('Three'));
    await t.pumpAndSettle();
    expect(find.text('Third'), findsOneWidget);
    await t.tap(find.text('One'));
    await t.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    final gesture = await t.startGesture(t.getCenter(find.text('One')));
    await gesture.moveBy(const Offset(35, 5));
    await t.pump();
    await gesture.moveTo(const Offset(610, 300));
    await t.pump();
    await gesture.up();
    await t.pumpAndSettle();
    expect(state.second, contains('one'));
    expect(find.text('Draft'), findsOneWidget);
    await t.tap(find.text('←'));
    await t.pumpAndSettle();
    expect(state.first, contains('one'));
    expect(find.text('Draft'), findsOneWidget);
  });

  test(
    'Typed dependent async validation drops stale replies, reset invalidates work',
    () async {
      final old = Completer<String?>();
      const enabled = WbField(id: 'enabled', initialValue: true);
      final text = WbField(
        id: 'text',
        initialValue: 'ok',
        validate: (s, v) {
          if (!v.read(enabled)) return null;
          return s == 'old'
              ? old.future
              : s.isEmpty
              ? 'Required'
              : null;
        },
      );
      final form = WbFormController([enabled, text]);
      addTearDown(form.dispose);
      form.set(text, 'old');
      final stale = form.validate();
      form.set(text, '');
      expect(await form.validate(), isFalse);
      expect(form.error(text), 'Required');
      form.set(enabled, false);
      expect(await form.validate(), isTrue);
      old.complete('Too late');
      expect(await stale, isFalse);
      expect(form.error(text), isNull);
      expect(form.dirty, isTrue);
      form.reset();
      expect(form.dirty, isFalse);
      expect(form.read(text), 'ok');
      expect(() => form.set<Object?>(enabled, 'bad'), throwsArgumentError);
    },
  );

  test(
    'Submission prevents duplicates, locks values and advances baseline only after success',
    () async {
      const field = WbField(id: 'title', initialValue: 'a');
      final form = WbFormController([field]);
      final saved = Completer<void>();
      form.set(field, 'b');
      final first = form.submit((values) async {
        expect(values.toMap(), {'title': 'b'});
        await saved.future;
      });
      expect(await form.submit((_) {}), isFalse);
      form.set(field, 'c');
      expect(form.read(field), 'b');
      saved.complete();
      expect(await first, isTrue);
      expect(form.dirty, isFalse);
      form.set(field, 'd');
      expect(await form.submit((_) => throw StateError('offline')), isFalse);
      expect(form.failure, isA<StateError>());
      expect(form.dirty, isTrue);
      form.reset(field);
      expect(form.read(field), 'b');
      form.dispose();
    },
  );

  testWidgets(
    'A composing draft never triggers validation or a premature submit',
    (t) async {
      final calls = <String>[];
      final field = WbField<String>(
        id: 'name',
        initialValue: '',
        validate: (v, _) {
          calls.add(v);
          return null;
        },
      );
      final form = WbFormController([field], debounce: Duration.zero);
      addTearDown(form.dispose);
      var submits = 0;
      await t.pumpWidget(
        host(
          WbFormTextField(
            controller: form,
            field: field,
            label: 'Name',
            onSubmitted: () => submits++,
          ),
        ),
      );
      await t.showKeyboard(find.byType(EditableText));
      void composing(String text) => t.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          composing: TextRange(start: 0, end: text.length),
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      composing('zhang');
      await t.pumpAndSettle();
      expect(form.dirty, isFalse);
      composing('张伟');
      await t.pumpAndSettle();
      expect(calls, isEmpty);
      t.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '张伟',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await t.testTextInput.receiveAction(TextInputAction.done);
      expect(submits, 0);
      await t.pumpAndSettle();
      expect(form.read(field), '张伟');
      expect(calls, ['张伟']);
      await t.testTextInput.receiveAction(TextInputAction.done);
      expect(submits, 1);
    },
  );

  testWidgets(
    'Property groups edit typed values, clear mixed hints and reset',
    (t) async {
      const field = WbField(id: 'format', initialValue: '');
      final form = WbFormController([field]);
      addTearDown(form.dispose);
      await t.pumpWidget(
        host(
          WbPropertyGrid(
            controller: form,
            properties: [
              WbProperty<String>(
                field: field,
                label: 'Format',
                group: 'Output',
                mixed: true,
                editor: (_, value, set) => TextButton(
                  onPressed: () => set('SVG'),
                  child: const Text('SVG'),
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Mixed values'), findsOneWidget);
      await t.tap(find.text('SVG'));
      await t.pumpAndSettle();
      expect(form.read(field), 'SVG');
      expect(find.text('Mixed values'), findsNothing);
      await t.tap(find.text('Restore'));
      await t.pumpAndSettle();
      expect(form.read(field), '');
      await t.tap(find.textContaining('Output'));
      await t.pumpAndSettle();
      expect(find.text('SVG'), findsNothing);
    },
  );
}
