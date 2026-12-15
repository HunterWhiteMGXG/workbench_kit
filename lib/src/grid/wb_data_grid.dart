import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../interaction/kit_ui.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';
import 'tsv.dart';

typedef WbGridCell = ({int row, int column});

/// Inclusive rectangle. [active] moves while [anchor] stays fixed with Shift.
class WbGridSelection {
  const WbGridSelection(this.anchor, this.active);
  final WbGridCell anchor, active;
  int get top => math.min(anchor.row, active.row);
  int get left => math.min(anchor.column, active.column);
  int get bottom => math.max(anchor.row, active.row);
  int get right => math.max(anchor.column, active.column);
  int get cellCount => (right - left + 1) * (bottom - top + 1);
  bool contains(WbGridCell cell) =>
      cell.row >= top &&
      cell.row <= bottom &&
      cell.column >= left &&
      cell.column <= right;
}

/// Wraps a cell's text, including any draft, for display outside edit mode.
/// Selection, accessibility and clipboard data still use the adapter's text.
typedef WbGridCellBuilder =
    Widget Function(BuildContext context, WbGridCell cell, Widget text);

class WbGridColumn {
  const WbGridColumn(
    this.label, {
    this.width = 150,
    this.editable = true,
    this.cellBuilder,
  }) : assert(width >= 48);
  final String label;
  final double width;
  final bool editable;
  final WbGridCellBuilder? cellBuilder;
}

/// Adapts application data to a rectangular text grid. The host must either
/// apply the entire batch or throw without changing any row. Change the
/// widget key when replacing or reordering the underlying data set.
abstract class WbGridAdapter {
  int get rowCount;
  List<WbGridColumn> get columns;
  String valueAt(WbGridCell cell);
  String? validate(WbGridCell cell, String text) => null;
  FutureOr<void> commit(Map<WbGridCell, String> changes);
}

/// A lazy row view for text data. Supports range navigation, TSV copy/paste,
/// local drafts, validation, cancellation and asynchronous batch commits.
class WbDataGrid extends StatefulWidget {
  const WbDataGrid({
    super.key,
    required this.adapter,
    required this.label,
    this.focusNode,
    this.onSelectionChanged,
    this.onError,
    this.strings,
    this.readOnly = false,
    this.initialSelection,
    this.showRowNumbers = false,
    this.rowHeight,
    this.headerHeight,
  }) : assert(rowHeight == null || rowHeight > 0),
       assert(headerHeight == null || headerHeight > 0);
  final WbGridAdapter adapter;
  final String label;
  final FocusNode? focusNode;
  final ValueChanged<WbGridSelection>? onSelectionChanged;
  final void Function(Object error, StackTrace stack)? onError;
  final WbStrings? strings;
  final bool readOnly;

  /// Applied on mount if both endpoints exist. Does not request focus.
  final WbGridSelection? initialSelection;

  /// Adds a one-based gutter outside the selectable data columns.
  final bool showRowNumbers;

  /// Preferred heights in logical pixels, expanded for large text as needed.
  final double? rowHeight, headerHeight;
  @override
  State<WbDataGrid> createState() => _GridState();
}

class _GridState extends State<WbDataGrid> {
  static const _first = (row: 0, column: 0);
  final _own = FocusNode(debugLabel: 'WbDataGrid');
  final _vertical = ScrollController(), _horizontal = ScrollController();
  FocusNode get _focus => widget.focusNode ?? _own;
  WbGridAdapter get data => widget.adapter;
  WbStrings get strings => widget.strings ?? WbStrings.of(context);
  bool get empty => data.rowCount == 0 || data.columns.isEmpty;
  bool _busy = false, _focused = false;
  WbGridSelection _range = const WbGridSelection(_first, _first);
  WbGridCell get _cell => _range.active;
  WbGridCell? _editing;
  String _draft = '';
  String? _message;
  int _generation = 0;
  Map<WbGridCell, String> _pending = {};
  Map<WbGridCell, String> _errors = {};
  double _height = 38;
  late List<double> _edges;
  WbGridCell? _dragStart;
  int? _dragPointer;
  bool _inBounds(WbGridCell p) =>
      p.row >= 0 &&
      p.column >= 0 &&
      p.row < data.rowCount &&
      p.column < data.columns.length;
  bool _writable(WbGridCell p) =>
      !widget.readOnly && data.columns[p.column].editable;
  String _value(WbGridCell p) => _pending[p] ?? data.valueAt(p);
  @override
  void initState() {
    super.initState();
    final initial = widget.initialSelection;
    if (initial != null &&
        _inBounds(initial.anchor) &&
        _inBounds(initial.active)) {
      _range = initial;
    }
  }

  @override
  void didUpdateWidget(WbDataGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    final invalid = !_inBounds(_cell) || !_inBounds(_range.anchor);
    if (invalid ||
        _pending.keys.any((c) => !_inBounds(c)) ||
        widget.readOnly != oldWidget.readOnly) {
      _generation++;
      if (invalid) _range = const WbGridSelection(_first, _first);
      _dragPointer = null;
      _dragStart = null;
      _clear();
      _busy = false;
    }
  }

  @override
  void dispose() {
    _generation++;
    _vertical.dispose();
    _horizontal.dispose();
    _own.dispose();
    super.dispose();
  }

  void _clear() {
    _editing = null;
    _pending = {};
    _errors = {};
    _message = null;
  }

  void _cancel() {
    _generation++;
    setState(_clear);
    _focus.requestFocus();
  }

  void _reveal(WbGridCell cell) {
    void show(ScrollController controller, double start, double end) {
      if (!controller.hasClients || !controller.position.hasContentDimensions) {
        return;
      }
      final p = controller.position;
      final offset = start < p.pixels
          ? start
          : math.max(p.pixels, end - p.viewportDimension);
      if (offset != p.pixels) {
        controller.jumpTo(offset.clamp(0.0, p.maxScrollExtent));
      }
    }

    show(_vertical, cell.row * _height, (cell.row + 1) * _height);
    show(_horizontal, _edges[cell.column], _edges[cell.column + 1]);
  }

  void _select(WbGridCell cell, {bool extend = false}) {
    if (_busy || !_inBounds(cell)) return;
    if (_editing != null && _editing != cell) {
      _commitEdit(next: cell, extend: extend);
      return;
    }
    _generation++;
    _focus.requestFocus();
    setState(() {
      _range = WbGridSelection(extend ? _range.anchor : cell, cell);
      if (_pending.isEmpty) _message = null;
    });
    _reveal(cell);
    widget.onSelectionChanged?.call(_range);
  }

  // The hit-tested cell keeps receiving mouse moves beyond its bounds. Touch
  // scrolling and the editor's own text selection stay with their recognizers.
  void _drag(PointerMoveEvent event, WbGridCell start) {
    if (event.pointer != _dragPointer ||
        _busy ||
        _editing != null ||
        !_inBounds(start)) {
      return;
    }
    final local = event.localPosition;
    final x =
        _edges[start.column] +
        (Directionality.of(context) == TextDirection.rtl
            ? _edges[start.column + 1] - _edges[start.column] - local.dx
            : local.dx);
    final column = _edges.indexWhere((edge) => edge > x);
    final to = (
      row: (start.row + (local.dy / _height).floor()).clamp(
        0,
        data.rowCount - 1,
      ),
      column: column < 0 ? data.columns.length - 1 : math.max(0, column - 1),
    );
    if (_dragStart == null) {
      if (start == to) return;
      _dragStart = start;
      if (!HardwareKeyboard.instance.isShiftPressed) _select(start);
    }
    if (to != _cell) _select(to, extend: true);
  }

  void _edit(WbGridCell cell) {
    if (_busy || _editing != null || !_inBounds(cell)) return;
    _select(cell);
    if (!_writable(cell)) {
      setState(() => _message = strings.readOnly);
      return;
    }
    setState(() {
      _editing = cell;
      _draft = _value(cell);
      if (_pending.isEmpty) _message = null;
    });
  }

  void _commitEdit({WbGridCell? next, bool extend = false, int tab = 0}) {
    final cell = _editing;
    if (cell == null || _busy) return;
    _editing = null;
    _focus.requestFocus();
    unawaited(
      _apply(
        {..._pending, cell: _draft},
        onSaved: () {
          // Do not reclaim focus if the user moved elsewhere during the save.
          if (!_focus.hasFocus) return;
          if (next != null) {
            _select(next, extend: extend);
          } else if (tab != 0) {
            final count = data.columns.length;
            final offset = cell.row * count + cell.column + tab;
            if (offset < 0) {
              _focus.previousFocus();
            } else if (offset >= count * data.rowCount) {
              _focus.nextFocus();
            } else {
              _select((row: offset ~/ count, column: offset % count));
            }
          }
        },
      ),
    );
  }

  Future<void> _apply(
    Map<WbGridCell, String> changes, {
    VoidCallback? onSaved,
  }) async {
    if (_busy || changes.isEmpty) return;
    final token = ++_generation;
    final errors = <WbGridCell, String>{};
    setState(() {
      _busy = true;
      _pending = changes;
      _errors = {};
      _message = null;
    });
    try {
      for (final e in changes.entries) {
        if (!_inBounds(e.key)) throw RangeError('Outside grid');
        final message = _writable(e.key)
            ? data.validate(e.key, e.value)
            : strings.readOnly;
        if (message != null) errors[e.key] = message;
      }
      if (errors.isNotEmpty) {
        final invalid = errors.keys.first;
        _errors = errors;
        _message =
            '${invalid.row + 1} · ${data.columns[invalid.column].label}  ${errors[invalid]}';
        _range = WbGridSelection(invalid, invalid);
        _reveal(invalid);
        widget.onSelectionChanged?.call(_range);
        return;
      }
      await data.commit(Map.unmodifiable(changes));
      if (mounted && token == _generation) _clear();
    } catch (e, stack) {
      if (!mounted || token != _generation) return;
      _message = strings.failed;
      widget.onError?.call(e, stack);
      return;
    } finally {
      if (mounted && token == _generation) setState(() => _busy = false);
    }
    if (mounted && token == _generation) onSaved?.call();
  }

  Future<void> _copy() async {
    final token = _generation;
    final lines = <String>[];
    for (var r = _range.top; r <= _range.bottom; r++) {
      lines.add(
        [
          for (var c = _range.left; c <= _range.right; c++)
            encodeTsvCell(_value((row: r, column: c))),
        ].join('\t'),
      );
    }
    try {
      final tsv = lines.join('\n');
      await Clipboard.setData(ClipboardData(text: tsv.isEmpty ? '""' : tsv));
    } catch (e, stack) {
      if (mounted && token == _generation) {
        setState(() => _message = strings.failed);
        widget.onError?.call(e, stack);
      }
    }
  }

  Future<void> _paste() async {
    if (_busy || widget.readOnly) return;
    final token = ++_generation;
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (!mounted || token != _generation || text == null || text.isEmpty) {
        return;
      }
      final changes = {..._pending};
      try {
        for (final cell in decodeTsv(text)) {
          final target = (
            row: _range.top + cell.row,
            column: _range.left + cell.column,
          );
          if (!_inBounds(target)) {
            setState(() => _message = strings.invalidCell);
            return;
          }
          if (!_writable(target)) {
            setState(() => _message = strings.readOnly);
            return;
          }
          changes[target] = cell.value;
        }
      } on FormatException {
        setState(() => _message = strings.invalidCell);
        return;
      }
      await _apply(changes);
    } catch (e, stack) {
      if (mounted && token == _generation) {
        setState(() => _message = strings.failed);
        widget.onError?.call(e, stack);
      }
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (empty || e is KeyUpEvent || _editing != null) {
      return KeyEventResult.ignored;
    }
    final kb = HardwareKeyboard.instance;
    final key = e.logicalKey, ctrl = kb.isControlPressed || kb.isMetaPressed;
    if (kb.isAltPressed) return KeyEventResult.ignored;
    if (ctrl && key == LogicalKeyboardKey.keyC) {
      if (e is KeyDownEvent) _copy();
    } else if (ctrl && key == LogicalKeyboardKey.keyV) {
      if (e is KeyDownEvent) _paste();
    } else if (ctrl && key == LogicalKeyboardKey.keyA) {
      _select(_first);
      _select((
        row: data.rowCount - 1,
        column: data.columns.length - 1,
      ), extend: true);
    } else if (key == LogicalKeyboardKey.escape &&
        _pending.isNotEmpty &&
        !_busy) {
      _cancel();
    } else if (isConfirm(key) || key == LogicalKeyboardKey.f2) {
      if (e is KeyDownEvent) _edit(_cell);
    } else {
      var r = _cell.row, c = _cell.column;
      if (key == LogicalKeyboardKey.arrowDown) {
        r++;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        r--;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        c++;
      } else if (key == LogicalKeyboardKey.arrowLeft) {
        c--;
      } else if (key == LogicalKeyboardKey.pageDown ||
          key == LogicalKeyboardKey.pageUp) {
        final step = _vertical.hasClients
            ? math.max(
                1,
                (_vertical.position.viewportDimension / _height).floor() - 1,
              )
            : 1;
        final delta = key == LogicalKeyboardKey.pageDown ? step : -step;
        r = (r + delta).clamp(0, data.rowCount - 1);
      } else if (key == LogicalKeyboardKey.home) {
        c = 0;
        if (ctrl) r = 0;
      } else if (key == LogicalKeyboardKey.end) {
        c = data.columns.length - 1;
        if (ctrl) r = data.rowCount - 1;
      } else {
        return KeyEventResult.ignored;
      }
      _select((row: r, column: c), extend: kb.isShiftPressed);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final t = WbTheme.of(context), colors = t.colors;
      final font = MediaQuery.textScalerOf(
        context,
      ).scale(t.body.fontSize ?? 14);
      final minHeight = font * 1.6 + 18;
      _height = math.max(widget.rowHeight ?? t.density.height + 6, minHeight);
      final headerHeight = math.max(widget.headerHeight ?? _height, minHeight);
      final gutter = widget.showRowNumbers
          ? math.max(48.0, font * (data.rowCount.toString().length * .7 + 2.3))
          : 0.0;
      _edges = [gutter];
      for (final column in data.columns) {
        _edges.add(_edges.last + column.width);
      }
      if (box.hasBoundedWidth && _edges.last < box.maxWidth) {
        _edges.last = box.maxWidth;
      }
      final edge = BorderSide(color: colors.border, width: .85);
      final outline = BorderSide(color: colors.accent, width: 2.5);
      Widget cellView(int r, int col) {
        final p = (row: r, column: col);
        final column = data.columns[col];
        final header = r < 0;
        final active = _cell == p, selected = _range.contains(p);
        final error = _errors[p];
        final text = header ? column.label : _value(p);
        final editing = p == _editing;
        final range = selected && _range.cellCount > 1;
        final label = Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.body.copyWith(
            color: error != null
                ? colors.error
                : header
                ? colors.muted
                : colors.foreground,
            fontWeight: header ? FontWeight.w600 : null,
          ),
        );
        return Container(
          width: _edges[col + 1] - _edges[col],
          height: header ? headerHeight : _height,
          foregroundDecoration: range && error == null
              ? BoxDecoration(
                  border: BorderDirectional(
                    start: col == _range.left ? outline : BorderSide.none,
                    end: col == _range.right ? outline : BorderSide.none,
                    top: r == _range.top ? outline : BorderSide.none,
                    bottom: r == _range.bottom ? outline : BorderSide.none,
                  ),
                )
              : null,
          decoration: BoxDecoration(
            color: header
                ? colors.canvas
                : selected
                ? colors.highlight
                : colors.surface,
            border: error != null
                ? Border.all(color: colors.error, width: 2)
                : active && _focused && !range
                ? Border.all(color: colors.accent, width: 1.5)
                : BorderDirectional(end: edge, bottom: edge),
          ),
          child: editing
              ? KitInput(
                  key: ValueKey(p),
                  label: column.label,
                  value: _draft,
                  autofocus: true,
                  selectAll: true,
                  onChanged: (v) => _draft = v,
                  onSubmitted: _commitEdit,
                  onKey: (e) {
                    if (e is! KeyDownEvent) return KeyEventResult.ignored;
                    if (e.logicalKey == LogicalKeyboardKey.escape) {
                      // Escape dismisses just this editor. A second Escape
                      // discards an earlier pending paste or failed batch.
                      setState(() => _editing = null);
                      _focus.requestFocus();
                      return KeyEventResult.handled;
                    }
                    if (isConfirm(e.logicalKey)) {
                      _commitEdit();
                      return KeyEventResult.handled;
                    }
                    if (e.logicalKey == LogicalKeyboardKey.tab) {
                      _commitEdit(
                        tab: HardwareKeyboard.instance.isShiftPressed ? -1 : 1,
                      );
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                )
              : Semantics(
                  header: header,
                  selected: header ? null : selected,
                  label: header ? text : '${r + 1} ${column.label}',
                  value: header ? null : text,
                  hint: error,
                  focusable: !header,
                  focused: active && _focused && _editing == null,
                  excludeSemantics: true,
                  onTap: header ? null : () => _select(p),
                  onLongPress: !header && _writable(p) ? () => _edit(p) : null,
                  child: Listener(
                    onPointerDown: header
                        ? null
                        : (event) {
                            _dragStart = null;
                            _dragPointer =
                                event.kind == PointerDeviceKind.mouse &&
                                    event.buttons == kPrimaryMouseButton &&
                                    _editing == null
                                ? event.pointer
                                : null;
                          },
                    onPointerMove: header ? null : (event) => _drag(event, p),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: header
                          ? null
                          : (_) => _select(
                              p,
                              extend: HardwareKeyboard.instance.isShiftPressed,
                            ),
                      onTap: header
                          ? null
                          : () {
                              if (_cell != p && _dragStart != p) {
                                _select(
                                  p,
                                  extend:
                                      HardwareKeyboard.instance.isShiftPressed,
                                );
                              }
                            },
                      onDoubleTap: header ? null : () => _edit(p),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: column.width < 96
                              ? 6
                              : column.width >= 150 && _height >= 60
                              ? 18
                              : 10,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: header
                              ? label
                              : column.cellBuilder?.call(context, p, label) ??
                                    label,
                        ),
                      ),
                    ),
                  ),
                ),
        );
      }

      Widget row(int r) => Row(
        children: [
          if (widget.showRowNumbers)
            ExcludeSemantics(
              child: Container(
                width: gutter,
                height: r < 0 ? headerHeight : _height,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: r < 0 ? colors.canvas : colors.surface,
                  border: BorderDirectional(end: edge, bottom: edge),
                ),
                child: Text(
                  r < 0 ? '#' : '${r + 1}',
                  style: t.body.copyWith(color: colors.muted),
                ),
              ),
            ),
          for (var c = 0; c < data.columns.length; c++) cellView(r, c),
        ],
      );
      return Focus(
        focusNode: _focus,
        includeSemantics: false,
        canRequestFocus: !empty,
        onFocusChange: (v) {
          // Expire pending clipboard reads without invalidating an active save.
          if (!v && !_busy) _generation++;
          setState(() => _focused = v);
        },
        onKeyEvent: _key,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.label,
          child: empty
              ? Center(child: Text(strings.empty))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _horizontal,
                        primary: false,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: _edges.last,
                          child: Column(
                            children: [
                              row(-1),
                              Expanded(
                                child: ListView.builder(
                                  controller: _vertical,
                                  primary: false,
                                  padding: EdgeInsets.zero,
                                  itemExtent: _height,
                                  itemCount: data.rowCount,
                                  itemBuilder: (_, r) => row(r),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_busy || _message != null)
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _busy ? strings.loading : _message!,
                                style: t.caption.copyWith(
                                  color: _busy ? colors.muted : colors.error,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (!_busy && _pending.isNotEmpty && _errors.isEmpty)
                            KitButton(
                              strings.retry,
                              () => _apply(_pending),
                              compact: true,
                            ),
                          if (!_busy)
                            KitButton(strings.cancel, _cancel, compact: true),
                        ],
                      ),
                  ],
                ),
        ),
      );
    },
  );
}
