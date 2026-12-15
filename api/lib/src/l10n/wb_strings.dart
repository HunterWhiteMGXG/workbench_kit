import 'package:flutter/widgets.dart';

/// Localizable control text. Use [WbStrings.of] or override a single field
/// with `WbSelect.strings` or `WbTree.strings`.
@immutable
class WbStrings {
  const WbStrings({
    this.placeholder = 'Select an option',
    this.search = 'Search',
    this.clear = 'Clear selection',
    this.loading = 'Loading…',
    this.empty = 'No results',
    this.error = 'Could not load options',
    this.retry = 'Retry',
    this.readOnly = 'Read only',
    this.selected = 'Selected',
    this.unavailable = 'Unavailable',
    this.skippedUnavailable = 'Skipped unavailable',
    this.optionPosition = _englishPosition,
    this.expanded = 'Expanded',
    this.collapsed = 'Collapsed',
    this.emptyTree = 'No items',
    this.emptyFolder = 'Empty folder',
    this.branchError = 'Load failed',
    this.invalidTree = 'Invalid tree data',
    this.commands = 'Search commands',
    this.recent = 'Recent',
    this.more = 'More',
    this.back = 'Back',
    this.rename = 'Rename',
    this.remove = 'Delete',
    this.cancel = 'Cancel',
    this.confirm = 'Confirm',
    this.requiredName = 'Enter a name',
    this.failed = 'Operation failed',
    this.resize = 'Resize panels',
    this.movePanel = 'Move to other pane',
    this.restore = 'Restore',
    this.mixed = 'Mixed values',
    this.noSelection = 'Select an item first',
    this.invalidCell = 'Invalid cell',
    this.copy = 'Copy',
    this.paste = 'Paste',
    this.edit = 'Edit',
    this.menu = 'Menu',
  });

  static const english = WbStrings();
  static const chinese = WbStrings(
    placeholder: '请选择',
    search: '搜索',
    clear: '清除选择',
    loading: '加载中…',
    empty: '没有匹配的结果',
    error: '加载失败',
    retry: '重试',
    readOnly: '只读',
    selected: '已选中',
    unavailable: '不可用',
    skippedUnavailable: '已跳过不可用选项',
    optionPosition: _chinesePosition,
    expanded: '已展开',
    collapsed: '已收起',
    emptyTree: '暂无节点',
    emptyFolder: '空目录',
    branchError: '加载失败',
    invalidTree: '树数据无效',
    commands: '搜索命令',
    recent: '最近使用',
    more: '更多',
    back: '返回',
    rename: '重命名',
    remove: '删除',
    cancel: '取消',
    confirm: '确认',
    requiredName: '请输入名称',
    failed: '操作失败',
    resize: '调整分栏',
    movePanel: '移至另一栏',
    restore: '还原',
    mixed: '多个值',
    noSelection: '请先选择一项',
    invalidCell: '单元格无效',
    copy: '复制',
    paste: '粘贴',
    edit: '编辑',
    menu: '菜单',
  );

  static WbStrings of(BuildContext context) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'zh'
      ? chinese
      : english;

  final String placeholder;
  final String search;
  final String clear;
  final String loading;
  final String empty;
  final String error;
  final String retry;

  final String readOnly;
  final String selected;
  final String unavailable;
  final String skippedUnavailable;
  final String expanded;
  final String collapsed;

  /// Spoken one-based index and total in the current list of options.
  final String Function(int position, int count) optionPosition;

  static String _englishPosition(int position, int count) =>
      '$position of $count';
  static String _chinesePosition(int position, int count) =>
      '第$position项，共$count项';

  final String emptyTree;
  final String emptyFolder;
  final String branchError;
  final String invalidTree;
  final String commands;
  final String recent;
  final String more;
  final String back;
  final String rename;
  final String remove;
  final String cancel;
  final String confirm;
  final String requiredName;
  final String failed;
  final String resize;
  final String movePanel;
  final String restore;
  final String mixed;
  final String noSelection;
  final String invalidCell;
  final String copy;
  final String paste;
  final String edit;
  final String menu;

  WbStrings copyWith({
    String? placeholder,
    String? search,
    String? clear,
    String? loading,
    String? empty,
    String? error,
    String? retry,
    String? readOnly,
    String? selected,
    String? unavailable,
    String? skippedUnavailable,
    String Function(int position, int count)? optionPosition,
    String? expanded,
    String? collapsed,
    String? movePanel,
    String? emptyTree,
    String? emptyFolder,
    String? branchError,
    String? invalidTree,
    String? commands,
    String? recent,
    String? more,
    String? back,
    String? rename,
    String? remove,
    String? cancel,
    String? confirm,
    String? requiredName,
    String? failed,
    String? resize,
    String? restore,
    String? mixed,
    String? noSelection,
    String? invalidCell,
    String? copy,
    String? paste,
    String? edit,
    String? menu,
  }) => WbStrings(
    placeholder: placeholder ?? this.placeholder,
    search: search ?? this.search,
    clear: clear ?? this.clear,
    loading: loading ?? this.loading,
    empty: empty ?? this.empty,
    error: error ?? this.error,
    retry: retry ?? this.retry,
    readOnly: readOnly ?? this.readOnly,
    selected: selected ?? this.selected,
    unavailable: unavailable ?? this.unavailable,
    skippedUnavailable: skippedUnavailable ?? this.skippedUnavailable,
    optionPosition: optionPosition ?? this.optionPosition,
    expanded: expanded ?? this.expanded,
    collapsed: collapsed ?? this.collapsed,
    movePanel: movePanel ?? this.movePanel,
    emptyTree: emptyTree ?? this.emptyTree,
    emptyFolder: emptyFolder ?? this.emptyFolder,
    branchError: branchError ?? this.branchError,
    invalidTree: invalidTree ?? this.invalidTree,
    commands: commands ?? this.commands,
    recent: recent ?? this.recent,
    more: more ?? this.more,
    back: back ?? this.back,
    rename: rename ?? this.rename,
    remove: remove ?? this.remove,
    cancel: cancel ?? this.cancel,
    confirm: confirm ?? this.confirm,
    requiredName: requiredName ?? this.requiredName,
    failed: failed ?? this.failed,
    resize: resize ?? this.resize,
    restore: restore ?? this.restore,
    mixed: mixed ?? this.mixed,
    noSelection: noSelection ?? this.noSelection,
    invalidCell: invalidCell ?? this.invalidCell,
    copy: copy ?? this.copy,
    paste: paste ?? this.paste,
    edit: edit ?? this.edit,
    menu: menu ?? this.menu,
  );
}
