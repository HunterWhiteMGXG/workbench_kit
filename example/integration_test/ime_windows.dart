import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

/// Interactive Windows check. Deliberately separate from the automated suite.
/// Type zhangwei, commit 张伟 using Microsoft Pinyin, then Down and Enter.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'S03 native IME and single selection',
    (t) async {
      final control = WbSelectController();
      const people = ['张伟 · 研发组', '张伟 · 设计组', '张伟 · 已停用'];
      final queries = <String>[];
      final changes = <String?>[];
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'WorkbenchSC'),
          home: WbTheme(
            data: WbThemeData.light,
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 460,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Microsoft Pinyin  ·  zhangwei → 张伟  ·  ↓  Enter',
                      ),
                      WbSelect<String, String>(
                        controller: control,
                        label: '负责人',
                        value: null,
                        labelOf: (s) => s,
                        idOf: (s) => s,
                        debounce: Duration.zero,
                        loadOptions: (q) {
                          if (q.isNotEmpty) queries.add(q);
                          return people.where((p) => p.contains(q)).toList();
                        },
                        strings: WbStrings.chinese,
                        isOptionEnabled: (s) => s != people.last,
                        onChanged: changes.add,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      for (var i = 0; i < 10; i++) {
        queries.clear();
        control.open();
        await t.pump();
        await t.pump();
        final field = t.widget<EditableText>(find.byType(EditableText));
        var composing = false;
        var committed = false;
        void onChanged() {
          final value = field.controller.value;
          composing |=
              value.isComposingRangeValid && !value.composing.isCollapsed;
          committed |= value.text == '张伟' && value.composing.isCollapsed;
        }

        field.controller.addListener(onChanged);
        debugPrint('Pinyin ready $i PID $pid');
        final timer = Stopwatch()..start();
        while (changes.length == i &&
            timer.elapsed <
                const Duration(
                  seconds: int.fromEnvironment(
                    'WB_IME_TIMEOUT',
                    defaultValue: 90,
                  ),
                )) {
          await t.pump(const Duration(milliseconds: 60));
          if (!control.isOpen && changes.length == i && queries.isEmpty) {
            control.open();
          }
        }
        field.controller.removeListener(onChanged);
        debugPrint(
          'Pinyin sample $i composed=$composing committed=$committed searches=${queries.length} picks=${changes.length}',
        );
        expect(
          composing,
          isTrue,
          reason: 'A native composing range is required.',
        );
        expect(
          committed,
          isTrue,
          reason: 'Use Microsoft Pinyin to commit 张伟 in the search field.',
        );
        expect(queries, ['张伟']);
        expect(changes.length, i + 1);
        expect(changes.last, people[1]);
        expect(control.isOpen, isFalse);
        // Check the close frame and focus handoff before reopening.
        await t.pump();
        await t.pump();
        expect(changes.length, i + 1);
      }
    },
    timeout: const Timeout(Duration(minutes: 18)),
  );
}
