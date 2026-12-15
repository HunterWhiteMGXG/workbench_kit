import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_kit/workbench_kit.dart';
import 'package:workbench_kit_example/main.dart' show ExamplePage;
import 'package:workbench_kit_example/studio.dart';

void main() {
  for (final width in [360.0, 800.0, 1440.0]) {
    for (final density in WbDensity.values) {
      testWidgets(
        'X02 Studio $width, ${density.name}, bilingual 200% text and both themes',
        (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width, 1150);
          t.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          for (final english in [false, true]) {
            for (final dark in [false, true]) {
              final theme = (dark ? WbThemeData.dark : WbThemeData.light)
                  .copyWith(density: density);
              await t.pumpWidget(
                MaterialApp(
                  locale: Locale(english ? 'en' : 'zh'),
                  supportedLocales: const [Locale('en'), Locale('zh')],
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  theme: ThemeData(
                    brightness: dark ? Brightness.dark : Brightness.light,
                  ),
                  builder: (_, child) => WbTheme(data: theme, child: child!),
                  home: const Scaffold(body: ExamplePage(child: Studio())),
                ),
              );
              await t.pumpAndSettle();

              Future<void> tab(String label) async {
                final target = find.text(label);
                await t.ensureVisible(target);
                await t.pumpAndSettle();
                await t.tap(target);
                await t.pumpAndSettle();
              }

              await tab(english ? 'Properties' : '属性');
              expect(find.byType(WbPropertyGrid), findsOneWidget);
              await tab(english ? 'Sizes' : '尺寸表');
              expect(find.byType(WbDataGrid), findsOneWidget);
              expect(find.text('1920'), findsOneWidget);
              await t.pumpWidget(const SizedBox());
            }
          }
        },
      );
    }
  }
}
