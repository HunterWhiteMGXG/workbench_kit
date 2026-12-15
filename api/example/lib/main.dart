import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';
import 'lab.dart';
import 'playground.dart';
import 'workspace.dart';
import 'studio.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) BrowserContextMenu.disableContextMenu();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks([
      'WorkbenchSC (Noto Sans SC subset)',
    ], license);
    yield LicenseEntryWithLineBreaks([
      'Roboto',
      'Roboto Mono',
    ], await rootBundle.loadString('assets/fonts/roboto_license.txt'));
    yield LicenseEntryWithLineBreaks([
      'Tabler Icons',
      'flutter_tabler_icons',
    ], await rootBundle.loadString('assets/fonts/tabler_license.txt'));
  });
  runApp(const WorkbenchExample());
}

class WorkbenchExample extends StatefulWidget {
  const WorkbenchExample({super.key});

  @override
  State<WorkbenchExample> createState() => _WorkbenchExampleState();
}

class _WorkbenchExampleState extends State<WorkbenchExample> {
  bool _inLab = !const {
    'playground',
    'tree',
    'workspace',
    'studio',
    'design',
  }.contains(Uri.base.queryParameters['page']);
  late bool _dark = _inLab;
  bool _en = false;
  int _page = switch (Uri.base.queryParameters['page']) {
    'tree' => 1,
    'workspace' => 2,
    'studio' => 3,
    'design' => 4,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final theme = _inLab
        ? labTheme(_dark)
        : _dark
        ? WbThemeData.dark
        : WbThemeData.light;
    final colors = theme.colors;
    return MaterialApp(
      title: 'Workbench Kit',
      debugShowCheckedModeBanner: false,
      locale: Locale(_en ? 'en' : 'zh'),
      supportedLocales: const [Locale('en'), Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'WorkbenchSC',
        brightness: _dark ? Brightness.dark : Brightness.light,
        colorSchemeSeed: colors.accent,
        scaffoldBackgroundColor: colors.surface,
        iconTheme: IconThemeData(color: colors.muted, size: 19),
        dividerColor: colors.border,
        splashFactory: NoSplash.splashFactory,
      ),
      builder: (context, child) => WbTheme(data: theme, child: child!),
      home: Builder(
        builder: (context) {
          if (_inLab) {
            return ComponentLab(
              onLanguage: () => setState(() => _en = !_en),
              onTheme: () => setState(() => _dark = !_dark),
              onExamples: (page) => setState(() {
                _inLab = false;
                _page = page;
              }),
            );
          }
          final width = MediaQuery.sizeOf(context).width;
          final small =
              width < 940 || MediaQuery.textScalerOf(context).scale(14) > 16;
          final tabLabels = [
            context.t('组件预览', 'Components'),
            context.t('树形视图', 'Tree'),
            context.t('工作台', 'Workspace'),
            context.t('多面板', 'Studio'),
            context.t('设计系统', 'Design system'),
          ];
          final tabs = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < tabLabels.length; i++)
                Semantics(
                  selected: _page == i,
                  child: InkWell(
                    onTap: () => setState(() => _page = i),
                    child: Container(
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(horizontal: small ? 8 : 14),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            width: 2,
                            color: _page == i
                                ? colors.accent
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Text(
                        tabLabels[i],
                        style: TextStyle(
                          fontSize: 14,
                          color: _page == i ? colors.accent : colors.muted,
                          fontWeight: _page == i
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: context.line)),
                    ),
                    child: PageWidth(
                      child: Column(
                        children: [
                          SizedBox(
                            height: 66,
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: context.t(
                                    '组件目录',
                                    'Component catalog',
                                  ),
                                  onPressed: () =>
                                      setState(() => _inLab = true),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                                if (small)
                                  const Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Brand(),
                                      ),
                                    ),
                                  )
                                else ...[
                                  const Brand(),
                                  const SizedBox(width: 40),
                                  tabs,
                                  const Spacer(),
                                ],
                                if (!small && width >= 1100) ...[
                                  Text(
                                    kitTag,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.muted,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  VerticalDivider(
                                    width: 1,
                                    indent: 24,
                                    endIndent: 24,
                                    color: context.line,
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                TextButton.icon(
                                  onPressed: () => setState(() => _en = !_en),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colors.foreground,
                                  ),
                                  icon: const Icon(
                                    Icons.translate_rounded,
                                    size: 17,
                                  ),
                                  label: Text(
                                    _en ? '中文' : 'EN',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                IconButton(
                                  tooltip: _dark
                                      ? context.t('浅色模式', 'Light mode')
                                      : context.t('深色模式', 'Dark mode'),
                                  icon: Icon(
                                    _dark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    size: 20,
                                    color: colors.foreground,
                                  ),
                                  onPressed: () =>
                                      setState(() => _dark = !_dark),
                                ),
                              ],
                            ),
                          ),
                          if (small)
                            SizedBox(
                              height: 44,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: tabs,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _page,
                      children: [
                        for (final (i, page) in const [
                          Playground(),
                          ResourceDemo(treeOnly: true),
                          ResourceDemo(),
                          Studio(),
                          DesignGallery(),
                        ].indexed)
                          ExcludeFocus(
                            excluding: i != _page,
                            child: ExamplePage(child: page),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExamplePage extends StatelessWidget {
  const ExamplePage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    primary: false,
    padding: EdgeInsets.only(
      top: MediaQuery.sizeOf(context).width < 720 ? 24 : 38,
      bottom: 48,
    ),
    child: PageWidth(child: child),
  );
}
