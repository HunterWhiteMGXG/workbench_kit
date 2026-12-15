import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:workbench_kit_example/main.dart' as app;
import 'package:workbench_kit_example/resources.dart';

/// Standalone target for flutter drive in profile mode (see the example README).
void main() => registerTreeScrollTest();

/// Each operation moves one row. FrameTimings measure Flutter build and raster
/// durations, not the end-to-end time between OS display refreshes.
void registerTreeScrollTest() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('P01 warm scroll through 10,000 visible entries', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('综合示例'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('树形视图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('万级树'));
    await tester.pumpAndSettle();
    final tree = find.byType(WbTree<Resource, String>);
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: tree, matching: find.byType(Scrollable)),
        )
        .position;
    final height = WbDensity.comfortable.height;
    expect(
      position.maxScrollExtent + position.viewportDimension,
      closeTo(10000 * height, 1),
    );
    tester.widget<WbTree<Resource, String>>(tree).focusNode!.requestFocus();
    await tester.pumpAndSettle();
    // Profile builds omit the debug names used for physical-key inference.
    await tester.sendKeyEvent(
      LogicalKeyboardKey.end,
      physicalKey: PhysicalKeyboardKey.end,
    );
    await tester.pumpAndSettle();
    expect(find.text('文件 100–99'), findsOneWidget);
    await tester.sendKeyEvent(
      LogicalKeyboardKey.home,
      physicalKey: PhysicalKeyboardKey.home,
    );
    await tester.pumpAndSettle();

    Future<void> scroll(int steps) async {
      for (var i = 0; i < steps; i++) {
        position.jumpTo(position.pixels + height);
        await tester.pump();
      }
    }

    await scroll(40);
    if (!kProfileMode) return;
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    final viewport = '${size.width} × ${size.height}';
    binding.reportData = {
      'viewport': viewport,
      'treeHeight': position.viewportDimension,
    };
    debugPrint(
      'P01 viewport $viewport, tree height ${position.viewportDimension}',
    );
    for (var run = 1; run <= 3; run++) {
      // Allow the engine to flush the preceding batch of frame timings.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      final frames = <FrameTiming>[];
      void collect(List<FrameTiming> batch) => frames.addAll(batch);
      binding.addTimingsCallback(collect);
      try {
        await scroll(150);
        await Future<void>.delayed(const Duration(milliseconds: 1200));
      } finally {
        binding.removeTimingsCallback(collect);
      }
      expect(frames.length, greaterThanOrEqualTo(100));
      String stats(Duration Function(FrameTiming) phase) {
        final samples = frames.map((f) => phase(f).inMicroseconds).toList()
          ..sort();
        final p95 = samples[(samples.length * .95).ceil() - 1];
        return '${p95 / 1000}/${samples.last / 1000}';
      }

      binding.reportData!['run$run'] = {
        'buildMicros': [for (final f in frames) f.buildDuration.inMicroseconds],
        'rasterMicros': [
          for (final f in frames) f.rasterDuration.inMicroseconds,
        ],
      };
      debugPrint(
        'P01 run $run n=${frames.length} p95/max ms '
        'build=${stats((f) => f.buildDuration)} '
        'raster=${stats((f) => f.rasterDuration)}',
      );
    }
  });
}
