import 'dart:developer' as developer;
import 'dart:isolate';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vm_service/vm_service_io.dart';
import 'package:workbench_kit/workbench_kit.dart';

/// Windows profile harness for local search latency and disposal checks.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'P02 and P03: warm open, navigate, replace and dispose',
    (tester) async {
      final people = List.generate(1000, (i) => 'Person $i');
      final entry = WbSelectController();
      final report = <String, dynamic>{};
      int? highlighted;

      Future<void> mount(int project) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 350,
                child: WbSelect<String, String>(
                  key: ValueKey(project),
                  label: 'Owner',
                  value: null,
                  controller: entry,
                  idOf: (v) => v,
                  labelOf: (v) => v,
                  onChanged: (_) {},
                  loadOptions: (q) =>
                      people.where((v) => v.contains(q)).take(50).toList(),
                  optionBuilder: (_, v, state) {
                    if (state.highlighted) {
                      highlighted = int.parse(v.split(' ').last);
                    }
                    return Text(v);
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      Future<void> waitFor(int target) async {
        for (var i = 0; i < 12; i++) {
          await tester.pump();
          if (highlighted == target &&
              tester
                  .widget<EditableText>(find.byType(EditableText))
                  .focusNode
                  .hasPrimaryFocus) {
            return;
          }
        }
        fail('No interactive result for $target');
      }

      Future<void> open() async {
        highlighted = null;
        entry.open();
        await waitFor(0);
      }

      Future<void> close() async {
        await tester.sendKeyEvent(
          LogicalKeyboardKey.escape,
          physicalKey: PhysicalKeyboardKey.escape,
        );
        await tester.pump();
        await tester.pump();
        expect(find.byType(EditableText), findsNothing);
      }

      await mount(0);
      for (var i = 0; i < 10; i++) {
        await open();
        await close();
      }
      for (var run = 1; run <= 3; run++) {
        final opens = <int>[], moves = <int>[];
        for (var i = 0; i < 100; i++) {
          final timer = Stopwatch()..start();
          await open();
          opens.add(timer.elapsedMicroseconds);
          timer.reset();
          await tester.sendKeyEvent(
            LogicalKeyboardKey.arrowDown,
            physicalKey: PhysicalKeyboardKey.arrowDown,
          );
          await waitFor(1);
          moves.add(timer.elapsedMicroseconds);
          await close();
        }
        report['run$run'] = {'openMicros': opens, 'moveMicros': moves};
        String stats(List<int> samples) {
          final sorted = [...samples]..sort();
          return '${sorted[94] / 1000}/${sorted.last / 1000}';
        }

        debugPrint(
          'P02 run $run p95/max ms open=${stats(opens)} move=${stats(moves)}',
        );
      }

      final uri = (await developer.Service.getInfo()).serverWebSocketUri!;
      final isolate = developer.Service.getIsolateId(Isolate.current)!;
      debugPrint('P03 attaching to the test isolate');
      final vm = await vmServiceConnectUri(
        uri.toString(),
      ).timeout(const Duration(seconds: 15));
      final tracked = <WeakReference<Object>>[];
      void track() {
        final editable = tester.widget<EditableText>(find.byType(EditableText));
        tracked.add(WeakReference(editable.controller));
        tracked.add(WeakReference(editable.focusNode));
        tracked.add(
          WeakReference(tester.state(find.byType(WbSelect<String, String>))),
        );
      }

      Future<int> collect() async {
        for (var i = 0; i < 2; i++) {
          await vm
              .getAllocationProfile(isolate, gc: true)
              .timeout(const Duration(seconds: 15));
          await tester.pump();
        }
        return tracked.where((ref) => ref.target != null).length;
      }

      try {
        for (var batch = 1; batch <= 2; batch++) {
          debugPrint('P03 mounting batch $batch');
          await mount(batch * 1000);
          for (var i = 0; i < 100; i++) {
            await open();
            await close();
          }
          for (var i = 0; i < 30; i++) {
            await open();
            track();
            await mount(batch * 1000 + i + 1);
            expect(find.byType(EditableText), findsNothing);
          }
          for (var i = 0; i < 30; i++) {
            await open();
            track();
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            expect(find.byType(EditableText), findsNothing);
            if (i < 29) await mount(batch * 1000 + i + 100);
          }
          final control = WeakReference(Object());
          debugPrint('P03 disposed batch $batch');
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          await tester.pumpAndSettle();
          final before = await collect();
          expect(control.target, isNull);
          // Flutter keeps TextInput._lastConnection until a new client attaches.
          // Only the final client's group may still be reachable at this point.
          expect(
            tracked.take(tracked.length - 3).any((r) => r.target != null),
            isFalse,
          );
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: TextField(autofocus: true))),
          );
          await tester.pump();
          await tester.pump();
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .focusNode
                .hasPrimaryFocus,
            isTrue,
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          final after = await collect();
          report['batch$batch'] = {
            'tracked': tracked.length,
            'retainedBeforeTransfer': before,
            'retainedAfterTransfer': after,
            'controlCollected': control.target == null,
          };
          debugPrint(
            'P03 batch $batch retained $before -> $after / ${tracked.length}',
          );
          expect(after, 0);
        }
      } finally {
        await vm.dispose();
        binding.reportData = report;
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
