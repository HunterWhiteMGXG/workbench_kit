import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'asset_grid.dart';
import 'catalog.dart';
import 'gallery.dart';
import 'lab_icons.dart';
import 'inspector.dart';
import 'members.dart';

class LabSample extends StatelessWidget {
  const LabSample({
    super.key,
    required this.item,
    required this.flag,
    required this.density,
    required this.expanded,
    required this.onExpand,
  });
  final Component item;
  final bool flag, expanded;
  final WbDensity density;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tight = MediaQuery.sizeOf(context).height < 890;
    final example = switch (item) {
      Component.grid => AssetGrid(readOnly: flag, density: density),
      Component.select => _Assignment(readOnly: flag),
      Component.form || Component.properties => _Fields(
        properties: item == Component.properties,
        flag: flag,
      ),
      Component.menu || Component.palette => _Commands(
        menu: item == Component.menu,
        canCopy: flag,
      ),
      _ => _FilePanels(item: item, flag: flag),
    };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: context.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: c.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              constraints: BoxConstraints(minHeight: tight ? 48 : 60),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: context.line)),
              ),
              child: Row(
                children: [
                  Icon(
                    item == Component.grid ? LabIcons.photo : item.icon,
                    size: 24,
                    color: c.muted,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      item.example.inLocale(context),
                      style: TextStyle(
                        fontSize: tight ? 17 : 20,
                        fontWeight: FontWeight.w600,
                        color: c.foreground,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onExpand,
                    tooltip: expanded
                        ? context.t('退出全屏', 'Exit full screen')
                        : context.t('全屏预览', 'Full screen'),
                    icon: Icon(
                      expanded
                          ? LabIcons.arrowsMinimize
                          : LabIcons.arrowsMaximize,
                      size: 23,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: WbTheme(
                data: WbTheme.of(context).copyWith(density: density),
                child: example,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Assignment extends StatefulWidget {
  const _Assignment({required this.readOnly});
  final bool readOnly;
  @override
  State<_Assignment> createState() => _AssignmentState();
}

class _AssignmentState extends State<_Assignment> {
  Member? owner = members.first;
  @override
  Widget build(BuildContext context) => _Centered(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Preview(asset: createAssets().first),
        const SizedBox(height: 24),
        WbSelect<Member, String>(
          label: context.t('素材负责人', 'Asset owner'),
          value: owner,
          idOf: (m) => m.id,
          labelOf: (m) => m.label(context),
          readOnly: widget.readOnly,
          allowClear: true,
          loadOptions: (q) => members.where((m) => m.matches(q)).toList(),
          isOptionEnabled: (m) => m.active,
          onChanged: (v) => setState(() => owner = v),
          valueBuilder: (_, m) => MemberRow(m),
          optionBuilder: (_, m, s) => MemberRow(m),
        ),
      ],
    ),
  );
}

class _Fields extends StatefulWidget {
  const _Fields({required this.properties, required this.flag});
  final bool properties, flag;
  @override
  State<_Fields> createState() => _FieldsState();
}

class _FieldsState extends State<_Fields> {
  late final title = WbField<String>(
    id: 'title',
    initialValue: 'Cover.png',
    validate: (s, _) =>
        s.trim().isEmpty ? context.t('标题不能为空', 'Enter a title') : null,
  );
  late final slug = WbField<String>(
    id: 'slug',
    initialValue: 'cover',
    validate: (s, _) => RegExp(r'^[a-z0-9-]+$').hasMatch(s)
        ? null
        : context.t(
            '仅限小写字母、数字和短横线',
            'Use lowercase letters, numbers or hyphens',
          ),
  );
  final publish = const WbField<bool>(id: 'publish', initialValue: true);
  late final form = WbFormController([title, slug, publish]);
  @override
  void initState() {
    super.initState();
    if (widget.properties) form.set(publish, false);
  }

  @override
  void dispose() {
    form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fields = {
      title: context.t('展示标题', 'Display title'),
      slug: context.t('访问路径', 'URL slug'),
    };
    final access = context.t('公开访问', 'Public access');
    if (widget.properties) {
      return WbPropertyGrid(
        controller: form,
        changedOnly: widget.flag,
        properties: [
          for (final field in fields.entries)
            WbProperty<String>(
              field: field.key,
              group: context.t('基本信息', 'General'),
              label: field.value,
              editor: (_, value, update) => WbFormTextField(
                controller: form,
                field: field.key,
                label: field.value,
                showLabel: false,
                showError: false,
              ),
            ),
          WbProperty<bool>(
            field: publish,
            label: access,
            group: context.t('可见性', 'Visibility'),
            editor: (_, value, update) => Align(
              alignment: Alignment.centerLeft,
              child: Switch(value: value, onChanged: update),
            ),
          ),
        ],
      );
    }
    return _Centered(
      child: WbForm(
        controller: form,
        builder: (context, controller) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in fields.entries) ...[
              WbFormTextField(
                controller: controller,
                field: field.key,
                label: field.value,
                enabled: !widget.flag,
              ),
              const SizedBox(height: 16),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(access),
              value: controller.read(publish),
              onChanged: widget.flag ? null : (v) => controller.set(publish, v),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: widget.flag || !controller.dirty
                      ? null
                      : () => controller.reset(),
                  child: Text(context.t('还原', 'Revert')),
                ),
                FilledButton(
                  onPressed:
                      widget.flag || !controller.dirty || controller.submitting
                      ? null
                      : () => controller.submit((_) {}),
                  child: Text(
                    controller.dirty
                        ? context.t('保存更改', 'Save changes')
                        : context.t('已保存', 'Saved'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Commands extends StatefulWidget {
  const _Commands({required this.menu, required this.canCopy});
  final bool menu, canCopy;
  @override
  State<_Commands> createState() => _CommandsState();
}

class _CommandsState extends State<_Commands> {
  static const items = [
    WbMenuItem.command('next'),
    WbMenuItem.command('previous'),
    WbMenuItem.command('copy'),
  ];
  final assets = createAssets();
  int index = 0;
  void move(int step) => setState(() => index = (index + step) % assets.length);
  @override
  Widget build(BuildContext context) {
    final asset = assets[index];
    return WbCommandScope(
      paletteShortcut: null,
      commands: [
        WbCommand(
          id: 'next',
          label: context.t('下一张', 'Next image'),
          run: () => move(1),
        ),
        WbCommand(
          id: 'previous',
          label: context.t('上一张', 'Previous image'),
          run: () => move(-1),
        ),
        WbCommand(
          id: 'copy',
          label: context.t('复制文件名', 'Copy file name'),
          disabledReason: widget.canCopy
              ? null
              : () => context.t('已禁用', 'Disabled'),
          run: () => copyText(
            context,
            asset.name,
            context.t('文件名已复制', 'File name copied'),
          ),
        ),
      ],
      child: _Centered(
        child: Column(
          children: [
            if (widget.menu)
              WbContextMenu(
                items: items,
                child: _Preview(asset: asset),
              )
            else
              _Preview(asset: asset),
            const SizedBox(height: 24),
            if (widget.menu)
              Builder(
                builder: (ctx) => OutlinedButton.icon(
                  onPressed: () {
                    final box = ctx.findRenderObject()! as RenderBox;
                    WbContextMenu.show(
                      ctx,
                      position: box.localToGlobal(Offset(0, box.size.height)),
                      items: items,
                    );
                  },
                  icon: const Icon(LabIcons.dots),
                  label: Text(context.t('打开菜单', 'Open menu')),
                ),
              )
            else
              WbCommandPalette(
                label: context.t('打开命令面板', 'Open command palette'),
              ),
          ],
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: child,
      ),
    ),
  );
}

class _Preview extends StatelessWidget {
  const _Preview({required this.asset});
  final Asset asset;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AspectRatio(aspectRatio: 2, child: Artwork(asset)),
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(asset.name, style: WbTheme.of(context).title),
          Text(
            '${asset.width} × ${asset.height} px',
            style: TextStyle(color: context.c.muted),
          ),
        ],
      ),
    ],
  );
}

class _FilePanels extends StatefulWidget {
  const _FilePanels({required this.item, required this.flag});
  final Component item;
  final bool flag;
  @override
  State<_FilePanels> createState() => _FilePanelsState();
}

class _FilePanelsState extends State<_FilePanels> {
  final assets = createAssets();
  final roots = [Asset('root', 'Campaign', '', '')];
  late Asset selected = assets.first;
  Set<String> expanded = {'root'};
  double ratio = .4;
  WbSplitSide? collapsed;
  WbDockState layout = WbDockState(
    first: ['files'],
    second: ['preview', 'sizes'],
    ratio: .4,
  );

  Asset? lookup(String id) =>
      [...roots, ...assets].where((file) => file.id == id).firstOrNull;
  bool isFolder(Asset file) => file == roots.first;
  void select(String id) => setState(() => selected = lookup(id)!);
  void expand(Set<String> ids) => setState(() => expanded = ids);
  Widget _node(BuildContext context, Asset file, WbTreeNodeState state) => Row(
    children: [
      if (isFolder(file))
        Icon(
          state.expanded ? LabIcons.folderOpen : LabIcons.folder,
          size: 19,
          color: context.c.accent,
        )
      else
        SizedBox(width: 36, height: 20, child: Artwork(file)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(file.name, overflow: TextOverflow.ellipsis, maxLines: 1),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final files = WbTree<Asset, String>(
      label: context.t('项目目录', 'Project tree'),
      roots: roots,
      idOf: (a) => a.id,
      labelOf: (a) => a.name,
      hasChildren: isFolder,
      selectedId: selected.id,
      expandedIds: expanded,
      enabled: item != Component.tree || !widget.flag,
      onSelected: select,
      onExpandedChanged: expand,
      nodeBuilder: _node,
      loadChildren: (_) => assets,
    );
    if (item == Component.files) {
      return WbFileExplorer<Asset, String>(
        label: item.example.inLocale(context),
        roots: roots,
        idOf: (a) => a.id,
        labelOf: (a) => a.name,
        hasChildren: isFolder,
        loadChildren: (_) => [...assets],
        selectedId: assets.isEmpty ? null : selected.id,
        expandedIds: expanded,
        onSelected: select,
        onExpandedChanged: expand,
        lookup: lookup,
        canModify: (a) => !isFolder(a),
        nodeBuilder: _node,
        validateName: (file, name) =>
            name.trim().isEmpty ||
                assets.any(
                  (a) =>
                      a != file &&
                      a.name.toLowerCase() == name.trim().toLowerCase(),
                )
            ? context.t('名称无效或重复', 'Invalid or duplicate name')
            : null,
        onRename: widget.flag
            ? (a, name) => setState(() => a.name = name.trim())
            : null,
        onDelete: (file) => setState(() {
          assets.remove(file);
          if (file == selected && assets.isNotEmpty) selected = assets.first;
        }),
      );
    }
    if (item == Component.tree) return files;
    final axis = widget.flag ? Axis.vertical : Axis.horizontal;
    final preview = _Centered(child: _Preview(asset: selected));
    if (item == Component.split) {
      return WbSplitView(
        axis: axis,
        first: files,
        second: preview,
        ratio: ratio,
        onChanged: (value) => setState(() => ratio = value),
        collapsed: collapsed,
        onCollapsedChanged: (side) => setState(() => collapsed = side),
      );
    }
    return WbDockLayout(
      axis: axis,
      layout: layout,
      onChanged: (state) => setState(() => layout = state),
      panels: [
        WbDockPanel(id: 'files', label: context.t('文件', 'Files'), child: files),
        WbDockPanel(
          id: 'preview',
          label: context.t('预览', 'Preview'),
          child: preview,
        ),
        WbDockPanel(
          id: 'sizes',
          label: context.t('尺寸', 'Size'),
          child: _Centered(
            child: Text(
              '${selected.name}\n${selected.width} × ${selected.height} px',
            ),
          ),
        ),
      ],
    );
  }
}
