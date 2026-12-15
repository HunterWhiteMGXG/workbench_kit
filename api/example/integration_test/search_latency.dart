import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

/// Measures debounced simulated searches on a live Windows profile build.
/// Excludes opening the control and the time spent composing text.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('P02 simulated query stages', (tester) async {
    final entry = WbSelectController();
    final timer = Stopwatch();
    var requestedAt = 0, returnedAt = 0, requests = 0;
    var painted = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 350,
              child: WbSelect<String, String>(
                controller: entry,
                label: 'Owner',
                value: null,
                labelOf: (v) => v,
                idOf: (v) => v,
                onChanged: (_) {},
                debounce: const Duration(milliseconds: 200),
                loadOptions: (query) async {
                  if (query.isEmpty) return const ['Initial'];
                  requests++;
                  requestedAt = timer.elapsedMicroseconds;
                  await Future<void>.delayed(
                    Duration(milliseconds: query == '张伟' ? 80 : 600),
                  );
                  returnedAt = timer.elapsedMicroseconds;
                  return ['Result $query'];
                },
                optionBuilder: (_, value, state) {
                  if (state.highlighted) painted = value;
                  return Text(value);
                },
              ),
            ),
          ),
        ),
      ),
    );
    entry.open();
    await tester.pumpAndSettle();
    final field = find.byType(EditableText);
    expect(
      tester.widget<EditableText>(field).focusNode.hasPrimaryFocus,
      isTrue,
    );
    final report = <String, dynamic>{'debounceMs': 200, 'unit': 'microseconds'};
    final fast = <List<int>>[], slow = <List<int>>[];
    // Alternate queries and discard one warm-up pair.
    for (var i = 0; i < 21; i++) {
      for (final query in ['张', '张伟']) {
        painted = '';
        requests = 0;
        requestedAt = returnedAt = 0;
        timer
          ..reset()
          ..start();
        // Start at the committed controller value. The native IME path has its
        // own interactive check. No platform text-input stub is involved here.
        final editor = tester.widget<EditableText>(field);
        editor.controller.value = TextEditingValue(
          text: query,
          selection: TextSelection.collapsed(offset: query.length),
        );
        expect(editor.controller.text, query);
        while (painted != 'Result $query' &&
            timer.elapsed < const Duration(seconds: 5)) {
          await tester.pump(const Duration(milliseconds: 2));
        }
        final end = timer.elapsedMicroseconds;
        timer.stop();
        expect(
          requests,
          1,
          reason:
              'query $query, visible $painted, field ${editor.controller.text}, open ${entry.isOpen}',
        );
        expect(painted, 'Result $query');
        expect(requestedAt, greaterThan(0));
        expect(returnedAt, greaterThan(requestedAt));
        expect(end, greaterThanOrEqualTo(returnedAt));
        if (i > 0) {
          (query == '张伟' ? fast : slow).add([
            requestedAt,
            returnedAt - requestedAt,
            end - returnedAt,
            end,
          ]);
        }
      }
    }
    report['fields'] = [
      'toRequest',
      'simulatedService',
      'responseToFrame',
      'total',
    ];
    for (final (ms, rows) in [(80, fast), (600, slow)]) {
      final p95 = [
        for (var i = 0; i < 4; i++)
          (rows.map((row) => row[i]).toList()..sort())[18],
      ];
      report['delay$ms'] = {'p95': p95, 'samples': rows};
      debugPrint('P02 simulated $ms ms, p95 us $p95');
    }
    binding.reportData = report;
    entry.close();
    await tester.pumpAndSettle();
  });
}
