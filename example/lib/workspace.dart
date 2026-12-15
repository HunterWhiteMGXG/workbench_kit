import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';
import 'members.dart';
import 'preview_art.dart';
import 'resources.dart';

class ResourceDemo extends StatefulWidget {
  const ResourceDemo({super.key, this.treeOnly = false});
  final bool treeOnly;

  @override
  State<ResourceDemo> createState() => _ResourceDemoState();
}

class _ResourceDemoState extends State<ResourceDemo> {
  DemoMode _mode = DemoMode.normal;
  bool _autumn = false;
  int _revision = 0;

  @override
  Widget build(BuildContext context) {
    final standalone = widget.treeOnly;
    final c = context.c;
    final compactToolbar = MediaQuery.sizeOf(context).width < 480;
    final modes = standalone
        ? [DemoMode.normal, DemoMode.folder, DemoMode.large]
        : DemoMode.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitleBlock(
          title: standalone
              ? 'WbTree'
              : context.t('资源工作台', 'Resource workspace'),
          api: standalone
              ? context.t('树形视图', 'Tree view')
              : 'WbTree + WbSelect',
          description: standalone
              ? context.t(
                  '按需加载目录，展开和选中状态由应用控制。切换到万级树可测试长列表导航。',
                  'Load folders on demand. Explore controlled expansion, selection and navigation across 10,000 rows.',
                )
              : context.t(
                  '选择项目文件，搜索并指派负责人。每个文件独立保存，切换场景会重置模拟数据。',
                  'Pick a file and assign an owner. Each file saves independently. Changing scenarios resets the sample data.',
                ),
        ),
        Material(
          clipBehavior: Clip.antiAlias,
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: context.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PopupMenuButton<bool>(
                          tooltip: context.t('切换项目', 'Switch project'),
                          initialValue: _autumn,
                          onSelected: (value) =>
                              setState(() => _autumn = value),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: false,
                              child: Text(context.t('春季发布', 'Spring launch')),
                            ),
                            PopupMenuItem(
                              value: true,
                              child: Text(context.t('秋季发布', 'Autumn launch')),
                            ),
                          ],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.layers_outlined,
                                  size: 20,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    _autumn
                                        ? context.t('秋季发布', 'Autumn launch')
                                        : context.t('春季发布', 'Spring launch'),
                                    style: TextStyle(
                                      color: c.foreground,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.unfold_more_rounded, size: 16),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.t('重置数据', 'Reset data'),
                          onPressed: () => setState(() => _revision++),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final mode in modes)
                          Semantics(
                            selected: _mode == mode,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: compactToolbar
                                    ? const Size(0, 34)
                                    : null,
                                padding: compactToolbar
                                    ? const EdgeInsets.symmetric(horizontal: 5)
                                    : null,
                                backgroundColor: _mode == mode
                                    ? c.highlight
                                    : null,
                                foregroundColor: _mode == mode
                                    ? c.accent
                                    : c.muted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontFamily: 'WorkbenchSC',
                                ),
                              ),
                              onPressed: () => setState(() => _mode = mode),
                              child: Text(mode.label(context)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: context.line),
              _Session(
                key: ValueKey((_revision, _autumn, _mode)),
                mode: _mode,
                autumn: _autumn,
                standalone: standalone,
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        Wrap(
          spacing: 24,
          runSpacing: 10,
          children: [
            for (final (key, action) in [
              ('↑ ↓', context.t('移动', 'Move')),
              ('← →', context.t('收起 / 展开', 'Collapse / expand')),
              ('Enter', context.t('确认 / 重试', 'Select / retry')),
              ('Home / End', context.t('首尾', 'First / last')),
              if (!standalone) ('Tab', context.t('切换焦点', 'Move focus')),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: c.canvas,
                      border: Border.all(color: context.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        key,
                        style: TextStyle(fontSize: 12, color: c.foreground),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      action,
                      style: TextStyle(fontSize: 12, color: c.muted),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _Session extends StatefulWidget {
  const _Session({
    super.key,
    required this.mode,
    required this.autumn,
    required this.standalone,
  });
  final DemoMode mode;
  final bool autumn, standalone;

  @override
  State<_Session> createState() => _SessionState();
}

class _Change {
  _Change(this.proposed);
  final Member? proposed;
  bool failed = false;
}

class _SessionState extends State<_Session> {
  late final _project = DemoProject(widget.mode, widget.autumn);
  late Set<String> _open = _project.initialExpansion;
  late String _selected = _project.files.keys.first;
  final _changes = <String, _Change>{};
  final _treeFocus = FocusNode(debugLabel: 'Project files');
  final _ownerFocus = FocusNode(debugLabel: 'Project owner');
  final _ownerController = WbSelectController();
  final _treeKey = GlobalKey();
  double? _ratio;
  WbSplitSide? _collapsed;
  bool _detail = false;
  bool _compact = false;

  @override
  void dispose() {
    _treeFocus.dispose();
    _ownerFocus.dispose();
    super.dispose();
  }

  Future<void> _assign(String fileId, Member? owner) async {
    if (_changes[fileId]?.failed == false) return;
    final change = _Change(owner);
    setState(() => _changes[fileId] = change);
    try {
      await _project.save(fileId, owner);
      if (!mounted || _changes[fileId] != change) return;
      setState(() => _changes.remove(fileId));
    } catch (_) {
      if (!mounted || _changes[fileId] != change) return;
      setState(() => change.failed = true);
    }
  }

  void _show(bool detail) {
    setState(() => _detail = detail);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (detail ? _ownerFocus : _treeFocus).requestFocus();
    });
  }

  Widget _tree(BuildContext context, bool narrow) {
    final c = context.c;
    return ColoredBox(
      color: widget.standalone ? c.surface : c.canvas,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 19, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10, bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('项目资源', 'Project files'),
                      style: TextStyle(
                        color: c.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!widget.standalone)
                    FocusTraversalOrder(
                      order: const NumericFocusOrder(0),
                      child: IconButton(
                        tooltip: context.t(
                          '搜索命令 · Ctrl+K',
                          'Commands · Ctrl+K',
                        ),
                        onPressed: () => WbCommandPalette.show(context),
                        icon: const Icon(
                          Icons.keyboard_command_key_rounded,
                          size: 17,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: WbTree<Resource, String>(
                key: _treeKey,
                focusNode: _treeFocus,
                label: context.t('项目资源', 'Project files'),
                density: _compact ? WbDensity.compact : WbDensity.comfortable,
                roots: _project.roots,
                idOf: (item) => item.id,
                labelOf: (item) => item.name(context),
                hasChildren: (item) => item.folder,
                loadChildren: _project.children,
                selectedId: _selected,
                expandedIds: _open,
                onExpandedChanged: (next) => setState(() => _open = next),
                onContextMenu: widget.standalone
                    ? null
                    : (item, point) {
                        if (!item.folder) setState(() => _selected = item.id);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!context.mounted) return;
                          WbContextMenu.show(
                            context,
                            position: point,
                            items: [
                              if (!item.folder)
                                const WbMenuItem.command('owner'),
                              if (!item.folder)
                                WbMenuItem.submenu(
                                  context.t('复制', 'Copy'),
                                  const [
                                    WbMenuItem.command('copy.name'),
                                    WbMenuItem.command('copy.id'),
                                  ],
                                ),
                              const WbMenuItem.command('tree.fold'),
                            ],
                          );
                        });
                        WidgetsBinding.instance.scheduleFrame();
                      },
                onSelected: (id) {
                  setState(() => _selected = id);
                  if (narrow) _show(true);
                },
                nodeBuilder: widget.standalone
                    ? null
                    : (context, item, state) => Row(
                        children: [
                          Icon(
                            item.folder
                                ? state.expanded
                                      ? Icons.folder_open_rounded
                                      : Icons.folder_outlined
                                : item.id.startsWith('f-intro') ||
                                      item.id == 'f-changes'
                                ? Icons.description_outlined
                                : Icons.image_outlined,
                            size: 18,
                            color: state.selected ? c.accent : c.muted,
                          ),
                          const SizedBox(width: 9),
                          Expanded(child: Text(item.name(context))),
                        ],
                      ),
              ),
            ),
            if (narrow)
              TextButton.icon(
                onPressed: () => _show(true),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(context.t('查看当前文件', 'View selected file')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _inspector(BuildContext context) {
    final c = context.c;
    final example = _open.take(4).join(', ');
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.t('受控状态', 'Controlled state'),
            style: WbTheme.of(context).title,
          ),
          const SizedBox(height: 20),
          for (final (label, value) in [
            ('selectedId', _selected),
            ('expandedIds', '{$example${_open.length > 4 ? ', …' : ''}}'),
            (context.t('展开目录数', 'Expanded folders'), '${_open.length}'),
          ]) ...[
            Text(label, style: TextStyle(fontSize: 13, color: c.muted)),
            const SizedBox(height: 5),
            SelectableText(
              value,
              style: TextStyle(
                fontSize: 14,
                color: c.foreground,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 18),
          ],
          Divider(color: context.line),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.t('紧凑行高', 'Compact rows'),
              style: WbTheme.of(context).body,
            ),
            value: _compact,
            onChanged: (value) => setState(() => _compact = value),
          ),
          Text(
            context.t(
              '收起目录会保留已选文件，再次展开时可看到选中标记。',
              'Collapsing a folder preserves selection. Expand it to see the selected file again.',
            ),
            style: TextStyle(fontSize: 13, height: 1.6, color: c.muted),
          ),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, bool narrow) {
    final c = context.c;
    final id = _selected;
    final resource = _project.files[id]!;
    final change = _changes[id];
    final failed = change?.failed == true;
    final busy = change != null && !failed;
    final owner = busy ? change.proposed : _project.owner(id);
    final label = context.t('负责人', 'Owner');
    final status = failed
        ? context.t('保存失败，已恢复原值', 'Save failed. Previous value restored.')
        : busy
        ? context.t('保存中…', 'Saving…')
        : context.t('已保存', 'Saved');
    final statusColor = failed
        ? c.error
        : busy
        ? c.accent
        : context.dark
        ? const Color(0xff76d4ad)
        : const Color(0xff187553);
    return Padding(
      padding: EdgeInsets.all(narrow ? 18 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (narrow)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _show(false),
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(context.t('返回资源', 'Back to files')),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 6,
            children: [
              Text(
                '${resource.parent.name(context)}  /  ${resource.file.name(context)}',
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              Text(
                id,
                style: TextStyle(
                  color: c.muted,
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: AspectRatio(
              aspectRatio: 3.75,
              child: CustomPaint(
                painter: CoverArt(
                  (id == 'f-splash' || id == 'f-old') != widget.autumn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                resource.file.name(context),
                style: TextStyle(
                  color: c.foreground,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      failed
                          ? Icons.error_outline
                          : busy
                          ? Icons.schedule_outlined
                          : Icons.check_circle_outline_rounded,
                      color: statusColor,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        status,
                        style: TextStyle(color: statusColor, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          WbSelect<Member, String>(
            key: ValueKey(id),
            controller: _ownerController,
            label: label,
            focusNode: _ownerFocus,
            value: owner,
            idOf: (person) => person.id,
            labelOf: (person) => person.label(context),
            valueBuilder: (_, person) => MemberRow(person),
            optionBuilder: (_, person, state) => MemberRow(person),
            isOptionEnabled: (person) => person.active,
            loadOptions: _project.search,
            onChanged: (person) => _assign(id, person),
            readOnly: busy,
            allowClear: true,
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  owner?.id ?? context.t('未指派', 'Unassigned'),
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              ),
              if (failed)
                TextButton.icon(
                  onPressed: () => _assign(id, change!.proposed),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: Text(context.t('重试', 'Retry')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('已复制', 'Copied')),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => WbCommandScope(
    commands: [
      if (!widget.standalone) ...[
        WbCommand(
          id: 'owner',
          label: context.t('更换负责人', 'Change owner'),
          keywords: const ['owner', '负责人'],
          group: context.t('资源', 'Resource'),
          disabledReason: () => _changes[_selected]?.failed == false
              ? context.t('保存中…', 'Saving…')
              : null,
          shortcut: const SingleActivator(
            LogicalKeyboardKey.keyE,
            control: true,
          ),
          shortcutLabel: 'Ctrl+E',
          run: () {
            setState(() {
              _detail = true;
              _collapsed = null;
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _ownerController.open();
            });
          },
        ),
        WbCommand(
          id: 'copy.id',
          label: context.t('复制资源 ID', 'Copy resource ID'),
          group: context.t('资源', 'Resource'),
          run: () => _copy(_selected),
        ),
        WbCommand(
          id: 'copy.name',
          label: context.t('复制文件名', 'Copy file name'),
          group: context.t('资源', 'Resource'),
          run: () => _copy(_project.files[_selected]!.file.name(context)),
        ),
      ],
      WbCommand(
        id: 'tree.fold',
        label: context.t('全部收起', 'Collapse all'),
        group: context.t('视图', 'View'),
        run: () => setState(() => _open = {}),
      ),
    ],
    child: LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 800;
        final narrow = !wide && !widget.standalone;
        final width = wide
            ? widget.standalone
                  ? box.maxWidth * .56
                  : 260.0
            : box.maxWidth;
        final standaloneStacked = widget.standalone && !wide;
        final tree = _tree(context, narrow);
        final inspector = widget.standalone
            ? _inspector(context)
            : _details(context, narrow);
        if (wide && !widget.standalone) {
          return SizedBox(
            height: 480,
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: WbSplitView(
                ratio: _ratio ?? 260 / (box.maxWidth - 10),
                minFirst: 205,
                minSecond: 370,
                collapsed: _collapsed,
                onCollapsedChanged: (v) => setState(() => _collapsed = v),
                onChanged: (ratio) => setState(() => _ratio = ratio),
                first: FocusTraversalOrder(
                  order: const NumericFocusOrder(1),
                  child: tree,
                ),
                second: FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: SingleChildScrollView(
                    primary: false,
                    child: inspector,
                  ),
                ),
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  width: width,
                  child: Visibility(
                    visible: !narrow || !_detail,
                    maintainState: true,
                    child: tree,
                  ),
                ),
                Container(
                  margin: EdgeInsets.only(left: wide ? width : 0),
                  decoration: wide
                      ? BoxDecoration(
                          border: Border(left: BorderSide(color: context.line)),
                        )
                      : null,
                  constraints: BoxConstraints(
                    minHeight: widget.standalone ? 400 : 454,
                  ),
                  child: standaloneStacked || (narrow && !_detail)
                      ? null
                      : inspector,
                ),
              ],
            ),
            if (standaloneStacked) ...[
              Divider(height: 1, color: context.line),
              inspector,
            ],
          ],
        );
      },
    ),
  );
}
