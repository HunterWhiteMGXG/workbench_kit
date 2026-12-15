import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../interaction/windows_accessibility.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';
import 'tree_index.dart';

part 'tree_view.dart';

/// Visual state passed to [WbTree.nodeBuilder]. Root depth is zero.
@immutable
class WbTreeNodeState {
  const WbTreeNodeState({
    required this.depth,
    required this.hasChildren,
    required this.expanded,
    required this.selected,
    required this.active,
    required this.enabled,
    required this.isLoading,
    required this.hasError,
    this.isEmpty = false,
  });

  final int depth;
  final bool hasChildren;
  final bool expanded;
  final bool selected;

  /// The keyboard cursor, independent of the committed selection.
  final bool active;
  final bool enabled;
  final bool isLoading;
  final bool hasError;

  /// Whether children have been loaded and the directory contains no items.
  final bool isEmpty;
}

/// A single-tab-stop, lazy tree with controlled expansion and leaf selection.
///
/// Supply finite height, immutable inputs and globally unique, stable IDs.
/// Loaded children survive collapse. Use a new [Key] for a new data source or
/// to invalidate the cache when reusing IDs with different children.
class WbTree<T extends Object, K extends Object> extends StatefulWidget {
  const WbTree({
    super.key,
    required this.label,
    required this.roots,
    required this.idOf,
    required this.labelOf,
    required this.hasChildren,
    required this.loadChildren,
    required this.selectedId,
    required this.expandedIds,
    required this.onSelected,
    required this.onExpandedChanged,
    this.nodeBuilder,
    this.onContextMenu,
    this.onActiveChanged,
    this.onLoadError,
    this.focusNode,
    this.strings,
    this.density,
    this.enabled = true,
  });

  final String label;
  final List<T> roots;
  final K Function(T) idOf;
  final String Function(T) labelOf;

  /// True for directories, including unloaded and empty directories.
  final bool Function(T) hasChildren;
  final FutureOr<List<T>> Function(T) loadChildren;
  final K? selectedId;
  final Set<K> expandedIds;

  /// Called only for a different leaf. The host owns [selectedId].
  final ValueChanged<K> onSelected;

  /// Reports a new immutable set. Rebuild to apply the proposed change.
  final ValueChanged<Set<K>> onExpandedChanged;

  /// Replaces only the label area. Use [labelOf] for an accessible name.
  final Widget Function(BuildContext, T, WbTreeNodeState)? nodeBuilder;

  /// Called with the target and global position, without selecting a file.
  final void Function(T item, Offset position)? onContextMenu;
  final ValueChanged<T>? onActiveChanged;

  /// Reports a failed load or invalid data. A null ID denotes invalid roots.
  final void Function(K? id, Object error, StackTrace stack)? onLoadError;

  /// Optional caller-owned focus node for the whole tree.
  final FocusNode? focusNode;
  final WbStrings? strings;
  final WbDensity? density;
  final bool enabled;

  @override
  State<WbTree<T, K>> createState() => _WbTreeState<T, K>();
}

class _WbTreeState<T extends Object, K extends Object>
    extends State<WbTree<T, K>> {
  final _ownedFocus = FocusNode(debugLabel: 'WbTree');
  final _scroll = ScrollController();
  final _index = TreeIndex<T, K>();
  K? _activeId;
  bool _focused = false;
  bool _invalid = false;
  bool _refreshPending = false;
  bool _revealPending = false;
  double _extent = 0;

  FocusNode get _focus => widget.focusNode ?? _ownedFocus;
  TreeEntry<T, K>? get _cursor =>
      _index.nearest(_activeId) ??
      _index.nearest(widget.selectedId) ??
      _index.visible.firstOrNull;

  @override
  void initState() {
    super.initState();
    _replaceRoots();
  }

  @override
  void didUpdateWidget(WbTree<T, K> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.roots, oldWidget.roots)) {
      _replaceRoots();
    } else if (!setEquals(widget.expandedIds, oldWidget.expandedIds)) {
      _refresh();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _ownedFocus.dispose();
    super.dispose();
  }

  void _replaceRoots() {
    try {
      _index.setRoots(widget.roots, widget.idOf, widget.hasChildren);
      _invalid = false;
    } catch (error, stack) {
      _index.setRoots([], widget.idOf, widget.hasChildren);
      _invalid = true;
      final roots = widget.roots;
      scheduleMicrotask(() {
        if (mounted && identical(roots, widget.roots)) {
          _report(null, error, stack);
        }
      });
    }
    _refresh();
  }

  void _report(K? id, Object error, StackTrace stack) {
    if (widget.onLoadError != null) {
      widget.onLoadError!(id, error, stack);
    } else if (kDebugMode) {
      debugPrint('WbTree ($id): $error');
    }
  }

  void _refresh() {
    _index.flatten(widget.expandedIds, _request);
    final previous = _activeId;
    _activeId = _index.nearest(_activeId)?.id;
    if (previous != _activeId && widget.onActiveChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _cursor != null) {
          widget.onActiveChanged?.call(_cursor!.item);
        }
      });
    }
    if (_focused) _revealAfterLayout();
  }

  void _request(TreeEntry<T, K> entry) {
    entry.loading = true;
    entry.failed = false;
    // A pre-expanded directory can be discovered during initState/build.
    scheduleMicrotask(() async {
      if (!mounted || !_index.contains(entry)) return;
      try {
        final children = await widget.loadChildren(entry.item);
        if (!mounted || !_index.contains(entry)) return;
        _index.attach(entry, children, widget.idOf, widget.hasChildren);
      } catch (error, stack) {
        if (!mounted || !_index.contains(entry)) return;
        entry.failed = true;
        _report(entry.id, error, stack);
      } finally {
        entry.loading = false;
        if (mounted &&
            _index.contains(entry) &&
            _index.positions.containsKey(entry.id)) {
          if (widget.expandedIds.contains(entry.id)) {
            _scheduleRefresh();
          } else if (widget.nodeBuilder != null) {
            // Custom content can display loading/error state even while shut.
            setState(() {});
          }
        }
      }
    });
  }

  // Coalesce batches of synchronous replies from pre-expanded directories.
  void _scheduleRefresh() {
    if (_refreshPending) return;
    _refreshPending = true;
    scheduleMicrotask(() {
      _refreshPending = false;
      if (mounted) setState(_refresh);
    });
  }

  void _toggle(TreeEntry<T, K> node) {
    final next = {...widget.expandedIds};
    if (!next.remove(node.id)) next.add(node.id);
    widget.onExpandedChanged(Set<K>.unmodifiable(next));
  }

  void _activate(TreeEntry<T, K> node, {bool retry = false}) {
    if (!widget.enabled || !_index.contains(node)) return;
    _focus.requestFocus();
    _move(node);
    if (!node.folder) {
      if (node.id != widget.selectedId) widget.onSelected(node.id);
    } else if (retry && node.failed && widget.expandedIds.contains(node.id)) {
      setState(() => _request(node));
    } else {
      _toggle(node);
    }
  }

  void _move(TreeEntry<T, K> node) {
    if (_activeId != node.id) setState(() => _activeId = node.id);
    _reveal();
    widget.onActiveChanged?.call(node.item);
  }

  void _menu(TreeEntry<T, K> node, Offset? position) {
    _focus.requestFocus();
    _move(node);
    final box = context.findRenderObject()! as RenderBox;
    widget.onContextMenu!(
      node.item,
      position ??
          box.localToGlobal(
            Offset(
              math.min(56, box.size.width / 2),
              (node.row + .75) * _extent - _scroll.offset,
            ),
          ),
    );
  }

  void _revealAfterLayout() {
    if (_revealPending) return;
    _revealPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealPending = false;
      if (mounted && _focused) _reveal();
    });
  }

  void _reveal() {
    final node = _cursor;
    if (!_scroll.hasClients || node == null) return;
    final position = _scroll.position;
    if (!position.hasContentDimensions) return;
    final top = _extent * node.row;
    final showStatus =
        node.folder &&
        widget.expandedIds.contains(node.id) &&
        (node.children?.isEmpty ?? true) &&
        position.viewportDimension >= _extent * 2;
    final bottom = top + _extent * (showStatus ? 2 : 1);
    final offset = position.pixels;
    final target = top < offset
        ? top
        : math.max(offset, bottom - position.viewportDimension);
    if (target != offset) {
      _scroll.jumpTo(target.clamp(0.0, position.maxScrollExtent));
    }
  }

  KeyEventResult _key(FocusNode focus, KeyEvent event) {
    final node = _cursor;
    final keyboard = HardwareKeyboard.instance;
    if (widget.enabled &&
        node != null &&
        widget.onContextMenu != null &&
        (event.logicalKey == LogicalKeyboardKey.contextMenu ||
            (event.logicalKey == LogicalKeyboardKey.f10 &&
                keyboard.isShiftPressed))) {
      if (event is KeyDownEvent) _menu(node, null);
      return KeyEventResult.handled;
    }
    if (!widget.enabled ||
        node == null ||
        event is KeyUpEvent ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final position = _index.positions[node.id]!;
    final entries = _index.visible;
    final open = node.folder && widget.expandedIds.contains(node.id);
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      final delta = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      _move(entries[(position + delta).clamp(0, entries.length - 1)]);
    } else if (key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.pageUp) {
      final step = _scroll.hasClients && _extent > 0
          ? math.max(
              1,
              (_scroll.position.viewportDimension / _extent).floor() - 1,
            )
          : 1;
      final delta = key == LogicalKeyboardKey.pageDown ? step : -step;
      _move(entries[(position + delta).clamp(0, entries.length - 1)]);
    } else if (key == LogicalKeyboardKey.home) {
      _move(entries.first);
    } else if (key == LogicalKeyboardKey.end) {
      _move(entries.last);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      if (node.folder && !open) {
        _toggle(node);
      } else if (open && node.children?.isNotEmpty == true) {
        _move(node.children!.first);
      }
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      if (open) {
        _toggle(node);
      } else if (node.parent != null) {
        _move(node.parent!);
      }
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) _activate(node, retry: true);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  WbTreeNodeState _nodeState(TreeEntry<T, K> node, K? active) =>
      WbTreeNodeState(
        depth: node.depth,
        hasChildren: node.folder,
        expanded: node.folder && widget.expandedIds.contains(node.id),
        selected: !node.folder && node.id == widget.selectedId,
        active: node.id == active,
        enabled: widget.enabled,
        isLoading: node.loading,
        hasError: node.failed,
        isEmpty: node.children?.isEmpty == true,
      );

  @override
  Widget build(BuildContext context) {
    final theme = WbTheme.of(context);
    final strings = widget.strings ?? WbStrings.of(context);
    final height =
        MediaQuery.textScalerOf(context).scale(theme.body.fontSize ?? 14) *
            (theme.body.height ?? 1.4) +
        2 * theme.unit;
    final extent = math.max(
      (widget.density ?? theme.density).height,
      height.ceilToDouble(),
    );
    if (extent != _extent && _focused) _revealAfterLayout();
    _extent = extent;
    final empty = _index.rows.isEmpty;
    final message = _invalid ? strings.invalidTree : strings.emptyTree;
    final active = _focused ? _cursor?.id : null;
    return Focus(
      focusNode: _focus,
      includeSemantics: false,
      canRequestFocus: widget.enabled,
      descendantsAreFocusable: false,
      onKeyEvent: _key,
      onFocusChange: (focused) {
        setState(() {
          _focused = focused;
          if (focused) {
            _activeId = _cursor?.id;
            if (_cursor != null) widget.onActiveChanged?.call(_cursor!.item);
            _revealAfterLayout();
          }
        });
      },
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.label,
        enabled: widget.enabled,
        focusable: widget.enabled,
        focused: _focused && empty,
        child: empty
            ? DecoratedBox(
                decoration: BoxDecoration(
                  border: _focused
                      ? Border.all(color: theme.colors.accent)
                      : null,
                  borderRadius: BorderRadius.circular(theme.radius),
                ),
                child: Center(
                  child: Text(
                    message,
                    style: theme.body.copyWith(
                      color: _invalid ? theme.colors.error : theme.colors.muted,
                    ),
                  ),
                ),
              )
            : ListView.builder(
                controller: _scroll,
                primary: false,
                padding: EdgeInsets.zero,
                itemExtent: _extent,
                itemCount: _index.rows.length,
                addAutomaticKeepAlives: false,
                addSemanticIndexes: false,
                itemBuilder: (context, index) {
                  final row = _index.rows[index];
                  final node = row.entry;
                  final state = _nodeState(node, active);
                  return _TreeRow(
                    key: ValueKey((node.id, row.status)),
                    onMenu:
                        !widget.enabled ||
                            row.status ||
                            widget.onContextMenu == null
                        ? null
                        : (point) => _menu(node, point),
                    label: widget.labelOf(node.item),
                    state: state,
                    status: row.status,
                    strings: strings,
                    activate: () => _activate(node, retry: row.status),
                    child: row.status
                        ? null
                        : widget.nodeBuilder?.call(context, node.item, state),
                  );
                },
              ),
      ),
    );
  }
}
