import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';

class _Asset {
  _Asset(this.id, this.name, this.width, this.height);
  final String id;
  String name, width, height;
  List<String> variants = ['PNG', 'WebP'];
}

class _Draft {
  _Draft(this.asset, this.english) {
    title = WbField<String>(
      id: 'title',
      initialValue: asset.name,
      validate: (text, values) =>
          text.trim().isEmpty ? tr('标题不能为空', 'Enter a title') : null,
    );
    slug = WbField<String>(
      id: 'slug',
      initialValue: asset.id,
      validate: (text, values) async {
        if (!values.read(publish)) return null;
        if (!RegExp(r'^[a-z0-9-]+$').hasMatch(text)) {
          return tr(
            '只允许小写字母、数字和短横线',
            'Use lowercase letters, numbers or hyphens',
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 260));
        return text == 'admin' ? tr('该路径已被占用', 'This path is reserved') : null;
      },
    );
    form = WbFormController([title, slug, publish, format]);
  }
  final _Asset asset;
  bool english;
  String tr(String zh, String en) => english ? en : zh;
  late final WbField<String> title, slug;
  final publish = const WbField<bool>(id: 'publish', initialValue: true);
  final format = const WbField<String>(id: 'format', initialValue: '');
  late final WbFormController form;
}

class _Sizes extends WbGridAdapter {
  _Sizes(this.assets, this.english, this.save);
  final List<_Asset> assets;
  final bool english;
  final Future<void> Function() save;
  @override
  late final columns = [
    WbGridColumn(english ? 'File' : '文件', width: 195, editable: false),
    WbGridColumn(english ? 'Width · px' : '宽度 · px', width: 126),
    WbGridColumn(english ? 'Height · px' : '高度 · px', width: 126),
    const WbGridColumn('ID', width: 154, editable: false),
  ];
  @override
  int get rowCount => assets.length;
  @override
  String valueAt(WbGridCell cell) {
    final a = assets[cell.row];
    return [a.name, a.width, a.height, a.id][cell.column];
  }

  @override
  String? validate(WbGridCell cell, String text) {
    final n = int.tryParse(text);
    return n == null || n < 1 || n > 16384
        ? (english ? 'Use 1–16384' : '请输入 1–16384 的整数')
        : null;
  }

  @override
  Future<void> commit(Map<WbGridCell, String> changes) async {
    final targets = {for (final p in changes.keys) p: assets[p.row]};
    await save();
    if (targets.values.any((a) => !assets.contains(a))) {
      throw StateError('Removed file');
    }
    for (final e in changes.entries) {
      final row = targets[e.key]!;
      if (e.key.column == 1) {
        row.width = e.value;
      } else {
        row.height = e.value;
      }
    }
  }
}

class Studio extends StatefulWidget {
  const Studio({super.key});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  static const ids = ['files', 'form', 'props', 'grid'];
  static WbDockState defaults() =>
      WbDockState(first: ['files'], second: ids.skip(1), ratio: .31);
  WbDockState layout = defaults();
  String? saved;
  bool fail = false;
  final folder = _Asset('folder', 'Campaign', '', '');
  late final roots = [folder];
  final assets = [
    _Asset('cover', 'Cover.png', '1920', '1080'),
    _Asset('splash', 'Splash.png', '1080', '2340'),
    _Asset('mark', 'Logo.svg', '512', '512'),
    _Asset('poster', 'Poster.png', '1080', '1440'),
    _Asset('banner', 'Banner.png', '2400', '720'),
    _Asset('avatar', 'Avatar.png', '320', '320'),
    _Asset('share', 'Share.png', '1200', '630'),
    _Asset('icon', 'Icon.svg', '64', '64'),
  ];
  int serial = 0;
  late _Asset selected = assets.first;
  final drafts = <String, _Draft>{};
  Set<String> expanded = {'folder'};
  bool get english => Localizations.localeOf(context).languageCode == 'en';
  @override
  void dispose() {
    for (final d in drafts.values) {
      d.form.dispose();
    }
    super.dispose();
  }

  void toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> write() async {
    final reject = fail;
    if (fail) setState(() => fail = false);
    await Future<void>.delayed(const Duration(milliseconds: 360));
    if (!mounted || reject) throw StateError('Simulated error');
  }

  void saveLayout() {
    setState(() => saved = jsonEncode(layout.toJson()));
    toast(context.t('布局已保存在当前会话', 'Layout saved for this session'));
  }

  void restoreLayout() {
    if (saved != null) {
      setState(
        () => layout = WbDockState.restore(
          jsonDecode(saved!) as Map<String, Object?>,
          ids,
        ),
      );
    }
  }

  void open(String id) =>
      setState(() => layout = layout.collapse(null).activate(id));
  Widget files(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 8, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.t('项目文件', 'Project files'),
                style: TextStyle(fontSize: 13, color: context.c.muted),
              ),
            ),
            IconButton(
              tooltip: context.t('新建文件', 'New file'),
              icon: const Icon(Icons.add_rounded),
              onPressed: () => setState(() {
                final id = 'asset-${++serial}';
                selected = _Asset(id, '$id.png', '640', '480');
                assets.add(selected);
                expanded = {'folder'};
              }),
            ),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: WbFileExplorer<_Asset, String>(
            key: ValueKey(serial),
            label: context.t('项目文件', 'Project files'),
            roots: roots,
            idOf: (a) => a.id,
            labelOf: (a) =>
                a == folder ? context.t('发布素材', 'Campaign') : a.name,
            hasChildren: (a) => a == folder,
            loadChildren: (_) => [...assets],
            selectedId: selected.id,
            expandedIds: expanded,
            onExpandedChanged: (v) => setState(() => expanded = v),
            onSelected: (id) =>
                setState(() => selected = assets.firstWhere((a) => a.id == id)),
            lookup: (id) => folder.id == id
                ? folder
                : assets.where((a) => a.id == id).firstOrNull,
            canModify: (a) =>
                a != folder && drafts[a.id]?.form.submitting != true,
            errorLabel: (e) => e is ArgumentError
                ? context.t('名称无效或重复', 'Invalid or duplicate file name')
                : context.t(
                    '操作失败，原文件未改变',
                    'Operation failed. Original file kept.',
                  ),
            validateName: (a, name) {
              if (name.contains('/') ||
                  name.contains('\\') ||
                  assets.any(
                    (b) => a != b && b.name.toLowerCase() == name.toLowerCase(),
                  )) {
                return context.t('名称无效或重复', 'Invalid or duplicate file name');
              }
              return null;
            },
            onRename: (a, name) async {
              await write();
              if (!mounted) return;
              setState(() => a.name = name);
            },
            onDelete: (a) async {
              if (assets.length == 1) throw ArgumentError('Keep one demo file');
              await write();
              setState(() {
                assets.remove(a);
                if (selected == a) selected = assets.first;
                drafts.remove(a.id)?.form.dispose();
              });
            },
            more: [
              WbMenuItem.submenu(context.t('打开面板', 'Show panel'), const [
                WbMenuItem.command('panel.form'),
                WbMenuItem.command('panel.props'),
                WbMenuItem.command('panel.grid'),
              ]),
            ],
            nodeBuilder: (context, a, s) => Row(
              children: [
                Icon(
                  a == folder
                      ? Icons.folder_open_rounded
                      : Icons.image_outlined,
                  size: 17,
                  color: s.selected ? context.c.accent : context.c.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    a == folder ? context.t('发布素材', 'Campaign') : a.name,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          context.t('右键打开菜单 · F2 重命名', 'Right click for menu · F2 to rename'),
          style: TextStyle(color: context.c.muted, fontSize: 12),
        ),
      ),
    ],
  );

  Widget actions(BuildContext context, _Draft d) => WbForm(
    controller: d.form,
    builder: (context, form) {
      final busy = form.submitting;
      final status = form.failure != null
          ? context.t('保存失败', 'Save failed')
          : busy
          ? context.t('保存中…', 'Saving…')
          : form.validating
          ? context.t('校验中…', 'Validating…')
          : form.hasErrors
          ? context.t('请检查字段', 'Check fields')
          : form.dirty
          ? context.t('未保存', 'Unsaved')
          : context.t('已保存', 'Saved');
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              style: TextStyle(
                fontSize: 13,
                color: form.failure != null || form.hasErrors
                    ? context.c.error
                    : context.c.muted,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: !busy && form.dirty ? () => form.reset() : null,
                child: Text(context.t('还原', 'Reset')),
              ),
              FilledButton(
                onPressed: busy || !form.dirty
                    ? null
                    : () => form.submit((values) async {
                        await write();
                        if (values.read(d.format).isNotEmpty) {
                          d.asset.variants = List.filled(
                            2,
                            values.read(d.format),
                          );
                        }
                      }),
                child: Text(
                  form.failure == null
                      ? context.t('保存更改', 'Save changes')
                      : context.t('重试', 'Retry'),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
  Widget form(BuildContext context, _Draft d) => WbForm(
    controller: d.form,
    builder: (context, f) {
      return ListView(
        primary: false,
        padding: const EdgeInsets.all(22),
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: context.c.highlight,
                  borderRadius: BorderRadius.circular(9),
                ),
                padding: const EdgeInsets.all(11),
                child: Icon(
                  Icons.image_outlined,
                  size: 25,
                  color: context.c.accent,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.asset.name,
                      style: TextStyle(
                        fontSize: 19,
                        color: context.c.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      context.t('发布设置', 'Publishing settings'),
                      style: TextStyle(color: context.c.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          WbFormTextField(
            controller: f,
            field: d.title,
            label: context.t('展示标题', 'Display title'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(context.t('公开访问', 'Public access'))),
              Switch(
                value: f.read(d.publish),
                onChanged: f.submitting ? null : (v) => f.set(d.publish, v),
              ),
            ],
          ),
          if (f.read(d.publish)) ...[
            WbFormTextField(
              controller: f,
              field: d.slug,
              label: context.t('访问路径', 'URL slug'),
            ),
            const SizedBox(height: 5),
            Text(
              context.t(
                '输入 admin 可测试异步校验。',
                'Try admin to test the async check.',
              ),
              style: TextStyle(fontSize: 12, color: context.c.muted),
            ),
          ],
          const SizedBox(height: 15),
          Divider(color: context.line),
          const SizedBox(height: 8),
          actions(context, d),
        ],
      );
    },
  );

  Widget properties(BuildContext context, _Draft d) {
    final publish = context.t('发布', 'Publishing');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: WbPropertyGrid(
            controller: d.form,
            properties: [
              WbProperty(
                field: d.title,
                label: context.t('展示标题', 'Display title'),
                group: publish,
                editor: (_, v, set) => WbFormTextField(
                  controller: d.form,
                  field: d.title,
                  showLabel: false,
                  showError: false,
                  label: context.t('展示标题', 'Display title'),
                ),
              ),
              WbProperty<bool>(
                field: d.publish,
                label: context.t('公开访问', 'Public access'),
                group: publish,
                editor: (_, v, set) => Align(
                  alignment: Alignment.centerLeft,
                  child: Switch(value: v, onChanged: set),
                ),
              ),
              WbProperty(
                field: d.slug,
                label: context.t('访问路径', 'URL slug'),
                group: publish,
                editor: (_, v, set) => WbFormTextField(
                  controller: d.form,
                  field: d.slug,
                  showLabel: false,
                  showError: false,
                  enabled: d.form.read(d.publish),
                  label: context.t('访问路径', 'URL slug'),
                ),
              ),
              WbProperty<String>(
                field: d.format,
                label: context.t('格式', 'Format'),
                group: context.t('导出版本 · 浅色与深色', 'Exports · Light and dark'),
                mixed: d.asset.variants.toSet().length > 1,
                editor: (_, v, set) => Wrap(
                  spacing: 8,
                  children: [
                    for (final item in ['PNG', 'WebP'])
                      ChoiceChip(
                        label: Text(item),
                        selected: v == item,
                        onSelected: (_) => set(item),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.all(14), child: actions(context, d)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      'files': context.t('文件', 'Files'),
      'form': context.t('发布表单', 'Publish'),
      'props': context.t('属性', 'Properties'),
      'grid': context.t('尺寸表', 'Sizes'),
    };
    final d = drafts.putIfAbsent(selected.id, () => _Draft(selected, english))
      ..english = english;
    final layoutGroup = context.t('布局', 'Layout');
    final save = context.t('保存布局', 'Save layout'),
        restore = context.t('恢复布局', 'Restore layout');
    final narrow = MediaQuery.sizeOf(context).width < 850;
    final largeType = MediaQuery.textScalerOf(context).scale(14) > 20;
    return WbCommandScope(
      commands: [
        for (final e in names.entries)
          WbCommand(
            id: 'panel.${e.key}',
            label: e.value,
            group: context.t('打开面板', 'Show panel'),
            run: () => open(e.key),
          ),
        WbCommand(
          id: 'layout.save',
          label: save,
          group: layoutGroup,
          run: saveLayout,
        ),
        WbCommand(
          id: 'layout.restore',
          label: restore,
          group: layoutGroup,
          run: restoreLayout,
          disabledReason: () =>
              saved == null ? context.t('请先保存布局', 'Save a layout first') : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TitleBlock(
            title: context.t('多面板编辑器', 'Panel studio'),
            api: 'WbDockLayout',
            description: context.t(
              '拖动标签调整停靠位置，双击分隔条可折叠面板。表单与属性共享当前文件的草稿。',
              'Drag tabs to dock them. Double-click the divider to collapse a pane. Publish and Properties share a draft per file.',
            ),
          ),
          Material(
            color: context.c.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: context.line),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      WbCommandPalette(
                        label: context.t('搜索命令   Ctrl+K', 'Commands   Ctrl+K'),
                      ),
                      Wrap(
                        spacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilterChip(
                            label: Text(context.t('下次操作失败', 'Fail next write')),
                            selected: fail,
                            onSelected: (v) => setState(() => fail = v),
                          ),
                          IconButton(
                            tooltip: save,
                            onPressed: saveLayout,
                            icon: const Icon(Icons.save_outlined),
                          ),
                          IconButton(
                            tooltip: restore,
                            onPressed: saved == null ? null : restoreLayout,
                            icon: const Icon(Icons.restore),
                          ),
                          IconButton(
                            tooltip: context.t('默认布局', 'Default layout'),
                            onPressed: () =>
                                setState(() => layout = defaults()),
                            icon: const Icon(Icons.view_quilt_outlined),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: context.line),
                SizedBox(
                  height: narrow
                      ? (largeType ? 1050 : 862)
                      : (largeType ? 590 : 490),
                  child: WbDockLayout(
                    layout: layout,
                    onChanged: (next) => setState(() => layout = next),
                    axis: narrow ? Axis.vertical : Axis.horizontal,
                    minFirst: narrow ? (largeType ? 350 : 230) : 220,
                    minSecond: narrow ? (largeType ? 565 : 410) : 300,
                    moveLabel: context.t('移到另一栏', 'Move to other pane'),
                    panels: [
                      WbDockPanel(
                        id: 'files',
                        label: names['files']!,
                        child: files(context),
                      ),
                      WbDockPanel(
                        id: 'form',
                        label: names['form']!,
                        child: KeyedSubtree(
                          key: ValueKey(selected.id),
                          child: form(context, d),
                        ),
                      ),
                      WbDockPanel(
                        id: 'props',
                        label: names['props']!,
                        child: properties(context, d),
                      ),
                      WbDockPanel(
                        id: 'grid',
                        label: names['grid']!,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: WbDataGrid(
                                key: ValueKey(
                                  assets.map((a) => a.id).join('/'),
                                ),
                                adapter: _Sizes(assets, english, write),
                                label: names['grid']!,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                context.t(
                                  '双击宽高编辑 · Shift + 方向键选区 · Ctrl+C / V 复制粘贴',
                                  'Double-click a size · Shift + arrows to select · Ctrl+C / V to copy and paste',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.c.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
