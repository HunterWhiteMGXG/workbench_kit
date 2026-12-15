import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'catalog.dart';
import 'gallery.dart';
import 'lab_icons.dart';
import 'inspector.dart';
import 'samples.dart';

WbThemeData labTheme(bool dark) => dark
    ? WbThemeData.dark.copyWith(
        colors: WbColors.dark.copyWith(
          surface: const Color(0xff16191e),
          canvas: const Color(0xff111419),
          highlight: const Color(0xff222f4b),
          foreground: const Color(0xfff3f5fa),
          muted: const Color(0xffb1bbcb),
          accent: const Color(0xff99b3ff),
          border: const Color(0xff46505f),
        ),
      )
    : WbThemeData.light;

class ComponentLab extends StatefulWidget {
  const ComponentLab({
    super.key,
    required this.onLanguage,
    required this.onTheme,
    required this.onExamples,
  });
  final VoidCallback onLanguage, onTheme;
  final ValueChanged<int> onExamples;

  @override
  State<ComponentLab> createState() => _ComponentLabState();
}

class _ComponentLabState extends State<ComponentLab> {
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = GlobalKey();
  final _scroll = ScrollController();
  bool _collapsed = false, _full = false, _docs = false;
  Component _item =
      Component.values
          .where((item) => item.api == Uri.base.queryParameters['component'])
          .firstOrNull ??
      Component.grid;
  late bool _flag = _item.defaultFlag;
  WbDensity _density = WbDensity.comfortable;
  int _revision = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _choose(Component item) {
    _scaffold.currentState?.closeDrawer();
    _top();
    setState(() {
      if (_item != item) {
        _item = item;
        _flag = item.defaultFlag;
        _density = WbDensity.comfortable;
      }
      _docs = _full = false;
    });
  }

  void _openSearch() {
    _scaffold.currentState?.closeDrawer();
    WbCommandPalette.show(_search.currentContext!);
  }

  Future<void> _repository() async {
    final uri = Uri.https('github.com', '/HunterWhiteMGXG/workbench_kit');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // A host without a registered URL handler can still copy the address.
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('GitHub'),
        content: SelectionArea(child: Text(uri.toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.t('关闭', 'Close')),
          ),
        ],
      ),
    );
  }

  void _guide() {
    _scaffold.currentState?.closeDrawer();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.t('快速开始', 'Quick start')),
        content: SizedBox(
          width: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ctx.t(
                  '在 Flutter 项目根目录运行以下命令，使用公开的 $kitTag 版本。',
                  'Run this in your Flutter project for the $kitTag release.',
                ),
              ),
              const SizedBox(height: 16),
              const SelectionArea(
                child: Text(
                  'flutter pub add workbench_kit --git-url=https://github.com/HunterWhiteMGXG/workbench_kit.git --git-ref=$kitTag',
                  style: TextStyle(fontFamily: 'RobotoMono', fontSize: 14),
                ),
              ),
              const SizedBox(height: 16),
              const SelectionArea(
                child: Text(
                  "import 'package:workbench_kit/workbench_kit.dart';",
                  style: TextStyle(fontFamily: 'RobotoMono', fontSize: 14),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ctx.t(
                  '在左侧找组件，调整属性后复制调用片段。数据和回调由你的项目提供。',
                  'Choose a component and copy its configured invocation. Supply your own models and callbacks.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onExamples(4);
            },
            child: Text(ctx.t('设计系统', 'Design system')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.t('关闭', 'Close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final screen = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final desktop = screen.width >= 1120 && scale <= 1.2;
    final tight = screen.height < 890;
    final showRail = desktop && !_collapsed && !_full;
    final rail = _CatalogRail(
      selected: _item,
      onChoose: _choose,
      onSearch: _openSearch,
      onGuide: _guide,
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openSearch,
        if (_full)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              setState(() => _full = false),
      },
      child: Focus(
        autofocus: true,
        canRequestFocus: true,
        skipTraversal: true,
        child: Scaffold(
          key: _scaffold,
          backgroundColor: c.canvas,
          drawer: desktop
              ? null
              : Drawer(
                  width: math.min(340, screen.width * .92),
                  backgroundColor: c.canvas,
                  child: SafeArea(child: rail),
                ),
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showRail)
                  SizedBox(
                    width: (screen.width * .186).clamp(232, 276),
                    child: rail,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WbCommandScope(
                        strings: WbStrings.of(context).copyWith(
                          commands: context.t('搜索组件', 'Search components'),
                        ),
                        commands: [
                          for (final item in Component.values)
                            WbCommand(
                              id: item.api,
                              label: item.name.inLocale(context),
                              group: item.category.label.inLocale(context),
                              keywords: [item.api, item.name.$1, item.name.$2],
                              run: () => _choose(item),
                            ),
                        ],
                        child: Builder(
                          key: _search,
                          builder: (context) =>
                              _topBar(context, desktop, tight, scale),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final sideBySide =
                                box.maxWidth >= 866 && scale <= 1.2;
                            final margin = tight ? 14.0 : 24.0;
                            final headerHeight = _full
                                ? 0.0
                                : (tight ? 132.0 : 166.0) * math.max(1, scale);
                            final stacked = !sideBySide && !_full;
                            final inspectorWidth = sideBySide
                                ? (box.maxWidth * .34).clamp(316.0, 402.0)
                                : box.maxWidth;
                            final stageHeight = math.max(
                              sideBySide ? 492.0 : 390.0,
                              box.maxHeight -
                                  headerHeight -
                                  margin * 2 -
                                  (tight ? 0 : 14),
                            );
                            final content = Padding(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                margin,
                                16,
                                margin,
                              ),
                              child: Flex(
                                direction: stacked
                                    ? Axis.vertical
                                    : Axis.horizontal,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width:
                                        box.maxWidth -
                                        32 -
                                        (stacked || _full
                                            ? 0
                                            : inspectorWidth + 12),
                                    height: stacked
                                        ? stageHeight.clamp(430, 620) *
                                              math.min(scale, 1.3)
                                        : stageHeight,
                                    child: LabSample(
                                      key: ValueKey((_item, _revision)),
                                      item: _item,
                                      flag: _flag,
                                      density: _density,
                                      expanded: _full,
                                      onExpand: () {
                                        _top();
                                        setState(() => _full = !_full);
                                      },
                                    ),
                                  ),
                                  if (!_full) ...[
                                    const SizedBox(width: 12, height: 12),
                                    SizedBox(
                                      width: stacked
                                          ? box.maxWidth - 32
                                          : inspectorWidth,
                                      height: stacked ? null : stageHeight,
                                      child: Inspector(
                                        key: ValueKey(_item),
                                        item: _item,
                                        flag: _flag,
                                        density: _density,
                                        onFlag: (v) =>
                                            setState(() => _flag = v),
                                        onDensity: (v) =>
                                            setState(() => _density = v),
                                        onReset: () => setState(() {
                                          _flag = _item.defaultFlag;
                                          _density = WbDensity.comfortable;
                                          _revision++;
                                        }),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                            return SingleChildScrollView(
                              controller: _scroll,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!_full)
                                    _heading(
                                      context,
                                      tight,
                                      sideBySide ? headerHeight : null,
                                    ),
                                  Offstage(
                                    offstage: _docs,
                                    child: ExcludeFocus(
                                      excluding: _docs,
                                      child: content,
                                    ),
                                  ),
                                  if (_docs) ApiReference(item: _item),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, bool desktop, bool tight, double scale) {
    final c = context.c;
    final narrow = MediaQuery.sizeOf(context).width < 680 || scale > 1.2;
    return Container(
      height: tight ? 52 : 60,
      padding: EdgeInsets.symmetric(horizontal: narrow ? 4 : 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.line)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: context.t('组件目录', 'Component catalog'),
            onPressed: () => desktop
                ? setState(() {
                    _collapsed = !_collapsed;
                    _full = false;
                  })
                : _scaffold.currentState?.openDrawer(),
            icon: Icon(
              desktop ? LabIcons.layoutSidebar : LabIcons.menu2,
              size: 24,
            ),
          ),
          if (!narrow) ...[
            const SizedBox(width: 14),
            Text(
              context.t('组件', 'Components'),
              style: TextStyle(color: c.muted, fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Text('/', style: TextStyle(color: c.muted)),
            ),
            Text(
              _item.category.label.inLocale(context),
              style: TextStyle(color: c.muted, fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Text('/', style: TextStyle(color: c.muted)),
            ),
          ],
          Expanded(
            child: Text(
              narrow ? 'Workbench Kit' : _item.api,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.foreground,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
            ),
          ),
          if (!desktop || _collapsed || _full)
            IconButton(
              tooltip: context.t('搜索组件', 'Search components'),
              onPressed: _openSearch,
              icon: const Icon(LabIcons.search),
            ),
          IconButton(
            tooltip: context.t('综合示例', 'Examples'),
            onPressed: () => widget.onExamples(0),
            icon: const Icon(LabIcons.apps),
          ),
          IconButton(
            tooltip: context.t('切换到英文', 'Switch to Chinese'),
            onPressed: widget.onLanguage,
            icon: const Icon(LabIcons.language),
          ),
          if (!narrow)
            IconButton(
              tooltip: 'GitHub',
              onPressed: _repository,
              icon: Icon(
                LabIcons.brandGithubFilled,
                color: c.foreground,
                size: 24,
              ),
            ),
          IconButton(
            tooltip: context.dark
                ? context.t('浅色模式', 'Light mode')
                : context.t('深色模式', 'Dark mode'),
            onPressed: widget.onTheme,
            icon: Icon(
              context.dark ? LabIcons.sun : LabIcons.moon,
              color: c.foreground,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, bool tight, double? height) {
    final c = context.c;
    final small = height == null;
    return Container(
      height: height,
      padding: EdgeInsets.only(
        left: small ? 16 : 26,
        right: 16,
        top: tight ? 14 : 20,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _item.name.inLocale(context),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: small
                      ? 26
                      : tight
                      ? 31
                      : 38,
                  height: 1.25,
                  letterSpacing: -.7,
                  color: c.foreground,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.highlight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _item.api,
                  style: TextStyle(
                    fontFamily: 'RobotoMono',
                    fontSize: small ? 14 : 17,
                    color: c.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: tight ? 4 : 8),
          Text(
            _item.description.inLocale(context),
            style: TextStyle(
              color: c.muted,
              fontSize: small || tight ? 15 : 17,
              height: 1.45,
            ),
          ),
          if (!small) const Spacer() else const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            children: [
              for (final docs in [false, true])
                Semantics(
                  selected: _docs == docs,
                  button: true,
                  child: InkWell(
                    onTap: () {
                      _top();
                      setState(() => _docs = docs);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: tight ? 9 : 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            width: 3,
                            color: _docs == docs
                                ? c.accent
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Text(
                        docs
                            ? context.t('API 文档', 'API reference')
                            : context.t('交互示例', 'Playground'),
                        style: TextStyle(
                          fontWeight: _docs == docs
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: small || tight ? 15 : 17,
                          color: _docs == docs ? c.accent : c.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogRail extends StatelessWidget {
  const _CatalogRail({
    required this.selected,
    required this.onChoose,
    required this.onSearch,
    required this.onGuide,
  });
  final Component selected;
  final ValueChanged<Component> onChoose;
  final VoidCallback onSearch, onGuide;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tight = MediaQuery.sizeOf(context).height < 890;
    final line = BorderSide(color: context.line);
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(right: line)),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              tight ? 16 : 20,
              19,
              tight ? 16 : 27,
            ),
            child: const Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Brand(large: true),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: OutlinedButton(
              onPressed: onSearch,
              style: OutlinedButton.styleFrom(
                minimumSize: Size(0, tight ? 38 : 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                side: BorderSide(color: c.border),
                foregroundColor: c.muted,
              ),
              child: Row(
                children: [
                  const Icon(LabIcons.search, size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.t('搜索组件', 'Search'),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  if (!large) const KeyHint('Ctrl K'),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10, tight ? 10 : 18, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in Category.values) ...[
                    if (group != Category.input)
                      Divider(
                        height: tight ? 16 : 28,
                        indent: 6,
                        endIndent: 6,
                        color: context.line,
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        tight ? 3 : 10,
                        8,
                        tight ? 3 : 8,
                      ),
                      child: Text(
                        group.label.inLocale(context),
                        style: TextStyle(
                          color: c.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    for (final item in Component.values.where(
                      (i) => i.category == group,
                    ))
                      _entry(context, item, tight),
                  ],
                ],
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 15),
            padding: EdgeInsets.symmetric(vertical: tight ? 5 : 10),
            decoration: BoxDecoration(border: Border(top: line)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: TextButton.icon(
                    onPressed: onGuide,
                    icon: Icon(LabIcons.book, color: c.muted),
                    style: TextButton.styleFrom(
                      foregroundColor: c.foreground,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    label: Text(context.t('快速开始', 'Quick start')),
                  ),
                ),
                if (!large) ...[
                  Text(kitTag, style: TextStyle(fontSize: 13, color: c.muted)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, Component item, bool tight) {
    final c = context.c;
    final active = selected == item;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? c.highlight : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('nav-${item.api}'),
          onTap: () => onChoose(item),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: tight ? 7 : 11,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 4,
                  color: active ? c.accent : Colors.transparent,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  color: active ? c.accent : c.muted,
                  size: tight ? 21 : 23,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    item.name.inLocale(context),
                    style: TextStyle(
                      fontSize: tight ? 15 : 17,
                      color: active ? c.accent : c.foreground,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KeyHint extends StatelessWidget {
  const KeyHint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      border: Border.all(color: context.c.border),
      borderRadius: BorderRadius.circular(5),
      color: context.c.surface,
    ),
    child: Text(text, style: TextStyle(color: context.c.muted, fontSize: 13)),
  );
}
