import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';
import 'lab_icons.dart';

typedef Caption = (String, String);

extension LocalCaption on Caption {
  String inLocale(BuildContext context) => context.t($1, $2);
}

enum Category {
  input(('输入与表单', 'Input & forms')),
  data(('数据展示', 'Data display')),
  navigation(('导航与命令', 'Navigation & commands')),
  layout(('工作区', 'Workspace'));

  const Category(this.label);
  final Caption label;
}

enum Component {
  select(
    Category.input,
    LabIcons.squareChevronDown,
    'WbSelect',
    ('选择器', 'Select'),
    ('素材负责人', 'Asset owner'),
    ('输入姓名或团队，选择一位负责人。', 'Search by name or team to assign an owner.'),
    ('只读', 'Read only'),
    'readOnly',
    [
      (
        'value',
        '父组件保存当前选项，传入 null 清空。',
        'Hold the selected object in the parent. Pass null to clear it.',
      ),
      (
        'idOf / labelOf',
        '分别返回唯一标识和可读名称。',
        'Provide a stable identity and an accessible label.',
      ),
      (
        'loadOptions',
        '根据查询返回同步或异步列表，旧请求不会覆盖新结果。',
        'Return matches directly or asynchronously. Stale results are ignored.',
      ),
      ('onChanged', '收到新的选项或 null。', 'Receives the new selection or null.'),
    ],
  ),
  form(
    Category.input,
    LabIcons.window,
    'WbForm',
    ('表单', 'Form'),
    ('发布设置', 'Publishing'),
    (
      '修改标题与访问路径，保存时检查输入。',
      'Edit the title and URL slug, then validate and save.',
    ),
    ('只读', 'Read only'),
    'enabled',
    [
      (
        'controller',
        '用 WbField 定义初始值和校验规则，宿主负责释放控制器。',
        'Create fields with initial values and validators. Dispose the controller in the host.',
      ),
      (
        'builder',
        '字段、校验或提交状态变化时重新构建。',
        'Rebuilds on edits, validation or submission.',
      ),
      (
        'submit',
        '校验通过后提交快照，成功后更新重置基线。',
        'Submit a validated snapshot. Success updates the reset baseline.',
      ),
    ],
  ),
  tree(
    Category.data,
    LabIcons.sitemap,
    'WbTree',
    ('树形视图', 'Tree'),
    ('项目目录', 'Project tree'),
    (
      '展开文件夹，使用方向键浏览，按 Enter 选择文件。',
      'Expand folders, navigate with arrow keys and press Enter to select.',
    ),
    ('禁用', 'Disabled'),
    'enabled',
    [
      (
        'roots',
        '提供稳定的根节点列表，树需要有界高度。',
        'Provide stable roots and a bounded height.',
      ),
      (
        'loadChildren',
        '只在首次展开时读取，折叠后保留缓存。',
        'Children load on first expansion and remain cached.',
      ),
      (
        'expandedIds',
        '用 onExpandedChanged 更新展开集合。',
        'Update the expanded set in onExpandedChanged.',
      ),
      (
        'selectedId',
        '用 onSelected 接收叶节点标识。',
        'Accept a leaf ID via onSelected.',
      ),
    ],
  ),
  grid(
    Category.data,
    LabIcons.table,
    'WbDataGrid',
    ('数据表格', 'Data grid'),
    ('素材尺寸', 'Asset sizes'),
    (
      '双击编辑，按住 Shift 扩展选区。',
      'Double-click to edit. Hold Shift to extend the selection.',
    ),
    ('只读', 'Read only'),
    'readOnly',
    [
      (
        'adapter',
        '实现 WbGridAdapter，提供行数、列定义、文本、校验和整批提交。',
        'Implement WbGridAdapter for rows, columns, text, validation and atomic commits.',
      ),
      (
        'label',
        '供辅助技术识别表格。表格需要有界高度。',
        'Accessible grid name. Place the grid inside a bounded height.',
      ),
      (
        'readOnly',
        '禁止编辑和粘贴，保留选择与复制。',
        'Disables editing and paste while preserving selection and copy.',
      ),
      (
        'initialSelection',
        '初次挂载时设置选区。行列从 0 开始，不含行号。',
        'Initial zero-based cell range, excluding row numbers.',
      ),
      (
        'onSelectionChanged',
        '拖动或按 Shift 加方向键后收到包含首尾单元格的矩形。',
        'Receives an inclusive rectangle after dragging or Shift + arrow keys.',
      ),
      (
        'showRowNumbers',
        '在数据列外显示行号，复制时不包含行号。',
        'Add a row gutter outside the copied data.',
      ),
      (
        'rowHeight / headerHeight',
        '分别设置数据行与表头高度，放大文字时自动增高。',
        'Preferred body and header heights expand for large text.',
      ),
      (
        'WbGridColumn.cellBuilder',
        '在单元格文字旁加入缩略图，编辑和复制仍使用原文本。',
        'Wrap the cell text with a thumbnail without changing editing or clipboard data.',
      ),
    ],
  ),
  properties(
    Category.data,
    LabIcons.adjustmentsHorizontal,
    'WbPropertyGrid',
    ('属性面板', 'Property grid'),
    ('素材属性', 'Asset properties'),
    (
      '编辑属性，按组折叠，或只查看已修改的字段。',
      'Edit grouped fields, collapse sections or review only changes.',
    ),
    ('仅看更改', 'Changes only'),
    'changedOnly',
    [
      (
        'controller',
        '和表单共享同一个 WbFormController。',
        'Share a WbFormController with the form.',
      ),
      (
        'properties',
        '每个 WbProperty 关联字段、分组、名称和编辑器。',
        'Associate each field with a group, label and editor.',
      ),
      (
        'changedOnly',
        '只列出相对上次保存有变化的属性。',
        'Include only properties changed since the last save.',
      ),
    ],
  ),
  files(
    Category.navigation,
    LabIcons.folder,
    'WbFileExplorer',
    ('文件浏览器', 'File explorer'),
    ('发布素材', 'Campaign files'),
    (
      '选中文件，按 F2 重命名或右键打开菜单。',
      'Select a file and press F2 to rename, or open its context menu.',
    ),
    ('允许重命名', 'Rename'),
    'onRename',
    [
      ('lookup', '根据稳定标识查找最新文件。', 'Resolve the current file by stable ID.'),
      (
        'onRename',
        '成功时更新名称，失败时抛出异常以保留对话框。',
        'Update on success. Throw to keep the dialog open on failure.',
      ),
      ('validateName', '返回错误原因或 null。', 'Return an error message or null.'),
      ('canModify', '按文件判断是否允许操作。', 'Determine whether an item is mutable.'),
    ],
  ),
  menu(
    Category.navigation,
    LabIcons.pointer,
    'WbContextMenu',
    ('右键菜单', 'Context menu'),
    ('文件操作', 'File actions'),
    (
      '右键单击或长按封面，也可按下方按钮打开菜单。',
      'Right-click or hold the cover, or use the menu button.',
    ),
    ('允许复制', 'Allow copy'),
    'disabledReason',
    [
      (
        'items',
        '通过 WbMenuItem.command 引用命令，submenu 创建子菜单。',
        'Reference commands with WbMenuItem.command or group them with submenu.',
      ),
      (
        'child',
        '包裹触发区域，外层提供 WbCommandScope。',
        'Wrap the target inside a WbCommandScope.',
      ),
      (
        'show',
        '也可传入全局坐标以编程方式打开。',
        'Open programmatically at a global position.',
      ),
    ],
  ),
  palette(
    Category.navigation,
    LabIcons.terminal2,
    'WbCommandPalette',
    ('命令面板', 'Command palette'),
    ('素材命令', 'Asset commands'),
    ('打开面板，搜索并执行命令。', 'Open the palette, find a command and run it.'),
    ('允许复制', 'Allow copy'),
    'disabledReason',
    [
      (
        'WbCommandScope',
        '用 commands 注册命令和可用状态。',
        'Register commands and availability in the surrounding scope.',
      ),
      ('label', '自定义打开面板的按钮文本。', 'Set the trigger button text.'),
      (
        'show',
        '从命令作用域内打开，返回命令是否成功执行。',
        'Open inside the scope. Returns whether execution succeeded.',
      ),
    ],
  ),
  split(
    Category.layout,
    LabIcons.layoutColumns,
    'WbSplitView',
    ('分栏', 'Split view'),
    ('文件与预览', 'Files & preview'),
    (
      '拖动分隔线调整比例，双击折叠或恢复。',
      'Drag the divider to resize. Double-click to collapse or restore.',
    ),
    ('纵向排列', 'Vertical'),
    'axis',
    [
      (
        'first / second',
        '放入两个有界面板。',
        'Supply the two panes inside bounded constraints.',
      ),
      (
        'ratio',
        '第一栏占可用空间的比例，范围为 0 到 1。',
        'The first pane’s fraction of the available space, from 0 to 1.',
      ),
      ('onChanged', '在宿主保存新比例。', 'Store the new ratio in the host.'),
      (
        'collapsed',
        '配合 onCollapsedChanged 控制折叠侧。',
        'Use onCollapsedChanged to control the collapsed side.',
      ),
    ],
  ),
  dock(
    Category.layout,
    LabIcons.layoutBoardSplit,
    'WbDockLayout',
    ('停靠布局', 'Dock layout'),
    ('素材工作区', 'Asset workspace'),
    ('拖动标签换栏，或使用标签旁的移动按钮。', 'Drag a tab across panes or use its move button.'),
    ('纵向排列', 'Vertical'),
    'axis',
    [
      (
        'panels',
        '为每个面板提供唯一 id、标签和内容。',
        'Provide a unique ID, label and child for each panel.',
      ),
      (
        'layout',
        '用 WbDockState 保存顺序、当前标签和分栏比例。',
        'Keep order, active panels and ratio in WbDockState.',
      ),
      (
        'onChanged',
        '接收布局快照，可通过 toJson 保存。',
        'Receive a snapshot and serialize it with toJson.',
      ),
    ],
  );

  const Component(
    this.category,
    this.icon,
    this.api,
    this.name,
    this.example,
    this.description,
    this.toggle,
    this.argument,
    this.parameters,
  );
  final Category category;
  final IconData icon;
  final String api, argument;
  final Caption name, example, description, toggle;
  final List<(String, String, String)> parameters;

  bool get hasDensity => const {grid, select, tree, files}.contains(this);
  bool get defaultFlag => const {files, menu, palette}.contains(this);
  bool get isLayout => this == split || this == dock;
  String snippet(BuildContext context, bool flag, WbDensity density) {
    final title = example.inLocale(context);
    final axis = flag ? 'vertical' : 'horizontal';
    final compact = density == WbDensity.compact;
    final code = switch (this) {
      grid =>
        """WbDataGrid(
  adapter: assets,
  label: '$title',
  readOnly: $flag,${compact ? '\n  rowHeight: 44,' : ''}
)""",
      select =>
        """WbSelect<Member, String>(
  label: '$title',
  value: owner,
  idOf: (m) => m.id,
  labelOf: (m) => m.label(context),
  loadOptions: search,
  onChanged: assign,
  allowClear: true,
  readOnly: $flag,
  density: WbDensity.${density.name},
)""",
      tree || files =>
        """$api<Asset, String>(
  label: '$title',
  roots: roots,
  idOf: (a) => a.id,
  labelOf: (a) => a.name,
  hasChildren: isFolder,
  loadChildren: loadFiles,
  selectedId: selected,
  expandedIds: expanded,
  onSelected: selectFile,
  onExpandedChanged: expand,${this == files ? '\n  lookup: lookup,\n  onRename: ${flag ? "rename" : "null"},' : '\n  enabled: ${!flag},\n  density: WbDensity.${density.name},'}
)""",
      form =>
        """WbForm(
  controller: form,
  builder: (_, controller) =>
    WbFormTextField(
      controller: controller,
      field: title,
      label: '${context.t('展示标题', 'Display title')}',
      enabled: ${!flag},
    ),
)""",
      properties =>
        """WbPropertyGrid(
  controller: form,
  properties: fields,
  changedOnly: $flag,
)""",
      menu || palette =>
        """WbCommandScope(
  commands: [
    WbCommand(
      id: 'copy',
      label: '${context.t('复制文件名', 'Copy file name')}',
      run: copyName,
      disabledReason: ${flag ? 'null' : "() => '${context.t('已禁用', 'Disabled')}'"},
    ),
  ],
  child: ${this == menu ? """WbContextMenu(
    items: const [
      WbMenuItem.command('copy'),
    ],
    child: preview,
  )""" : 'const WbCommandPalette()'},
)""",
      split =>
        """WbSplitView(
  axis: Axis.$axis,
  first: files,
  second: preview,
  ratio: ratio,
  onChanged: resize,
  collapsed: collapsed,
  onCollapsedChanged: collapse,
)""",
      dock =>
        """WbDockLayout(
  axis: Axis.$axis,
  panels: panels,
  layout: layout,
  onChanged: updateLayout,
)""",
    };
    if (this != files || !compact) return code;
    return "WbTheme(\n  data: WbTheme.of(context).copyWith(\n    density: WbDensity.compact,\n  ),\n  child: ${code.replaceAll('\n', '\n  ')},\n)";
  }
}
