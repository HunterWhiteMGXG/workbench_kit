import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/latest_query.dart';
import '../interaction/composition.dart'
    if (dart.library.js_interop) '../interaction/composition_web.dart';
import '../interaction/popup_layout.dart';
import '../interaction/windows_accessibility.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';

part 'select_view.dart';

/// Visual state for an option's non-interactive content.
@immutable
class WbOptionState {
  const WbOptionState({
    required this.highlighted,
    required this.selected,
    required this.enabled,
  });

  final bool highlighted;
  final bool selected;
  final bool enabled;
}

/// Opens one mounted selector from a local command. No selection state is held.
class WbSelectController {
  VoidCallback? _open;
  VoidCallback? _close;
  bool Function()? _isOpen;

  /// Whether the attached field is displaying its options.
  bool get isOpen => _isOpen?.call() ?? false;
  void open() => _open?.call();

  /// Dismiss without selecting an item, even during a pending query.
  void close() => _close?.call();

  void _detach(VoidCallback owner) {
    if (_open != owner) return;
    _open = null;
    _close = null;
    _isOpen = null;
  }
}

/// A controlled, searchable single-select. Requires an [Overlay] ancestor.
///
/// [value] is independent of the result list. Always use a stable [idOf] and
/// give the widget a new [Key] when switching to an unrelated data source.
/// The loader owns matching and ordering. An empty query requests suggestions.
class WbSelect<T extends Object, K extends Object> extends StatefulWidget {
  const WbSelect({
    super.key,
    required this.label,
    required this.value,
    required this.idOf,
    required this.labelOf,
    required this.loadOptions,
    required this.onChanged,
    this.isOptionEnabled,
    this.optionBuilder,
    this.valueBuilder,
    this.onLoadError,
    this.focusNode,
    this.controller,
    this.strings,
    this.density,
    this.enabled = true,
    this.readOnly = false,
    this.allowClear = false,
    this.debounce = const Duration(milliseconds: 200),
  });

  final String label;
  final T? value;
  final K Function(T) idOf;
  final String Function(T) labelOf;
  final FutureOr<List<T>> Function(String query) loadOptions;

  /// Reports a new selection or explicit clear. Rebuild with the new [value].
  final ValueChanged<T?> onChanged;
  final bool Function(T)? isOptionEnabled;

  /// Replaces only the visual content. The row owns gestures and semantics.
  final Widget Function(BuildContext, T, WbOptionState)? optionBuilder;
  final Widget Function(BuildContext, T)? valueBuilder;

  /// Called for current failures only. Stale completions are discarded.
  final void Function(Object error, StackTrace stack)? onLoadError;

  /// Optional caller-owned entry focus node. Never disposed by this widget.
  final FocusNode? focusNode;
  final WbSelectController? controller;
  final WbStrings? strings;
  final WbDensity? density;
  final bool enabled;
  final bool readOnly;
  final bool allowClear;
  final Duration debounce;

  @override
  State<WbSelect<T, K>> createState() => _WbSelectState<T, K>();
}

enum _Phase { composing, loading, failed, ready }

// Flutter 3.44 can keep a detached OverlayPortal state as a semantic traversal
// key. Keep its widget and builders independent of the owner after disposal.
class _PortalContent {
  _PortalContent(this.anchor, this.popup);
  WidgetBuilder? anchor;
  Widget Function(BuildContext, OverlayChildLayoutInfo)? popup;

  Widget buildAnchor(BuildContext context) =>
      anchor?.call(context) ?? const SizedBox.shrink();
  Widget buildPopup(BuildContext context, OverlayChildLayoutInfo info) =>
      popup?.call(context, info) ?? const SizedBox.shrink();
  void detach() {
    anchor = null;
    popup = null;
  }
}

class _WbSelectState<T extends Object, K extends Object>
    extends State<WbSelect<T, K>> {
  final _portal = OverlayPortalController();
  late final _content = _PortalContent(_buildAnchor, _buildOverlay);
  final _ownedEntry = FocusNode(debugLabel: 'WbSelect entry');
  final _search = FocusNode(debugLabel: 'WbSelect search', skipTraversal: true);
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _request = LatestQuery<List<T>>();

  FocusNode get _entry => widget.focusNode ?? _ownedEntry;
  bool get _open => _portal.isShowing;
  bool get _editable => widget.enabled && !widget.readOnly;
  bool get _clearable => _editable && widget.allowClear && widget.value != null;
  bool get _composing =>
      _platformComposing ||
      (_text.value.isComposingRangeValid && !_text.value.composing.isCollapsed);
  WbStrings get _strings => widget.strings ?? WbStrings.of(context);
  WbThemeData get _theme => WbTheme.of(context);
  WbSelect<T, K> get _config => widget;

  void _setHover(bool hovered) => setState(() => _hover = hovered);

  bool _hover = false;
  bool _focused = false;
  bool _commitFrame = false;
  bool _platformComposing = false;
  VoidCallback? _stopWatching;
  _Phase _phase = _Phase.loading;
  List<T> _items = const [];
  int _index = -1;
  K? _preferred;
  String? _lastQuery;

  bool _enabled(T item) => widget.isOptionEnabled?.call(item) ?? true;
  K? get _selected => widget.value == null ? null : widget.idOf(widget.value!);

  @override
  void initState() {
    super.initState();
    _bind();
    _text.addListener(_onEdit);
    _search.addListener(_onSearchFocus);
  }

  void _bind() {
    widget.controller
      ?.._open = _show
      .._close = _close
      .._isOpen = () => _open;
  }

  @override
  void didUpdateWidget(WbSelect<T, K> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(_show);
      _bind();
    }
    if (!_open) return;
    if (!_editable || widget.focusNode != oldWidget.focusNode) {
      _request.invalidate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close(restore: false);
      });
    } else if (_phase == _Phase.ready &&
        (_index < 0 || !_enabled(_items[_index]))) {
      _skipped = null;
      _index = _items.indexWhere(
        (v) => widget.idOf(v) == _preferred && _enabled(v),
      );
      if (_index < 0) _index = _items.indexWhere(_enabled);
      _reveal();
    }
  }

  @override
  void dispose() {
    _loadingSpeech?.cancel();
    _content.detach();
    widget.controller?._detach(_show);
    _request.invalidate();
    _stopWatching?.call();
    _text.dispose();
    _search.dispose();
    _ownedEntry.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearchFocus() {
    if (!_open) return;
    if (!_search.hasFocus) {
      _close(restore: false);
      return;
    }
    if (windowsAccessibility && _phase == _Phase.loading) {
      _protectLoading = false;
      // Only protect a sustained loading cue on entry. Results remain
      // usable immediately. Fast replies and user input take precedence.
      _loadingSpeech?.cancel();
      _loadingSpeech = Timer(const Duration(milliseconds: 180), () {
        _protectLoading = true;
        _loadingSpeech = Timer(const Duration(milliseconds: 1200), () {
          if (mounted &&
              _open &&
              _editable &&
              _search.hasPrimaryFocus &&
              _phase == _Phase.ready) {
            setState(_refreshSearchSemantics);
          }
        });
      });
    }
    _stopWatching ??= watchComposition((active) {
      _platformComposing = active;
      if (active) {
        _onEdit();
      } else {
        // The final edit can arrive just after compositionend.
        scheduleMicrotask(() {
          if (mounted && _open && _search.hasFocus) _onEdit();
        });
      }
    });
  }

  void _show() {
    if (!_editable || _open) return;
    _text.clear();
    _preferred = _selected;
    _commitFrame = false;
    _entry.requestFocus();
    _portal.show();
    _load('', immediate: true);
    // Wait for the overlay (including its web semantics input) to be attached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open && _editable) _search.requestFocus();
    });
  }

  void _close({bool restore = true}) {
    if (!_open) return;
    _loadingSpeech?.cancel();
    _skipped = null;
    _portal.hide();
    _stopWatching?.call();
    _stopWatching = null;
    _platformComposing = false;
    _request.invalidate();
    _items = const [];
    _index = -1;
    if (restore && _entry.canRequestFocus) _entry.requestFocus();
    setState(() {});
  }

  void _onEdit() {
    if (!_open || !_editable) return;
    if (_composing) {
      _loadingSpeech?.cancel();
      _request.invalidate();
      _lastQuery = null;
      setState(() {
        _skipped = null;
        _phase = _Phase.composing;
        _items = const [];
        _index = -1;
      });
      return;
    }
    if (_phase == _Phase.composing) {
      // Some platforms send the commit and the Enter action in the same frame.
      _commitFrame = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _commitFrame = false);
    }
    final query = _text.text;
    if (query == _lastQuery) return;
    _load(query, immediate: query.isEmpty);
  }

  void _load(String query, {required bool immediate}) {
    _loadingSpeech?.cancel();
    _skipped = null;
    _lastQuery = query;
    setState(() {
      _phase = _Phase.loading;
      _items = const [];
      _index = -1;
    });
    final idOf = widget.idOf;
    final loadOptions = widget.loadOptions;
    _request.run(
      delay: immediate ? Duration.zero : widget.debounce,
      load: () async {
        final results = List<T>.unmodifiable(await loadOptions(query));
        final ids = <K>{};
        for (final item in results) {
          if (!ids.add(idOf(item))) {
            throw StateError('WbSelect requires a unique id for each option.');
          }
        }
        return results;
      },
      onData: (results) {
        setState(() {
          _items = results;
          _phase = _Phase.ready;
          _index = results.indexWhere(
            (item) => widget.idOf(item) == _preferred && _enabled(item),
          );
          if (_index < 0) _index = results.indexWhere(_enabled);
          _preferred = _index < 0 ? null : widget.idOf(results[_index]);
        });
        _reveal();
        if (_loadingSpeech?.isActive != true || !_protectLoading) {
          _refreshSearchSemantics();
        }
      },
      onError: (error, stack) {
        setState(() => _phase = _Phase.failed);
        _refreshSearchSemantics();
        widget.onLoadError?.call(error, stack);
      },
    );
  }

  void _pick(T item) {
    if (!_open || !_editable || !_enabled(item) || _composing) return;
    final changed = _selected != widget.idOf(item);
    _close();
    if (changed) widget.onChanged(item);
  }

  void _clear() {
    if (!_clearable) return;
    _close();
    _entry.requestFocus();
    widget.onChanged(null);
  }

  void _submit() {
    if (!_open || !_editable || _composing || _commitFrame) return;
    if (_phase == _Phase.failed) {
      _load(_text.text, immediate: true);
    } else if (_index >= 0) {
      _pick(_items[_index]);
    }
  }

  void _highlight(int i, {bool scroll = false, int? skippedFrom}) {
    if (_index == i || !_enabled(_items[i])) return;
    _loadingSpeech?.cancel();
    setState(() {
      _index = i;
      _skipped = null;
      _preferred = widget.idOf(_items[i]);
    });
    if (scroll) {
      _reveal();
      _refreshSearchSemantics(
        skippedFrom: skippedFrom,
        skippedCount: skippedFrom == null ? 0 : (i - skippedFrom).abs(),
      );
    }
  }

  // The global key keeps the editor, input connection and selection alive
  // when Windows receives a new semantic focus target. No change during IME.
  final _editorKey = GlobalKey();
  Timer? _loadingSpeech;
  bool _protectLoading = false;
  int _statusRevision = 0;
  String? _skipped;

  void _refreshSearchSemantics({int? skippedFrom, int skippedCount = 0}) {
    _loadingSpeech?.cancel();
    if (!windowsAccessibility || !_search.hasPrimaryFocus || _composing) return;
    _statusRevision++;
    _skipped = skippedFrom == null
        ? null
        : skippedCount == 1
        ? widget.labelOf(_items[skippedFrom])
        : '$skippedCount';
  }

  void _move(int delta, {bool page = false}) {
    if (_items.isEmpty || _index < 0) return;
    final step = page && _scroll.hasClients
        ? math.max(1, (_scroll.position.viewportDimension / _rowHeight).floor())
        : 1;
    final target = (_index + step * delta).clamp(0, _items.length - 1);
    for (var i = target; i >= 0 && i < _items.length; i += delta) {
      if (_enabled(_items[i])) {
        _highlight(
          i,
          scroll: true,
          skippedFrom: !page && i != target ? target : null,
        );
        return;
      }
    }
    if (!page && target != _index) {
      // An unavailable last (or first) row cannot become the cursor.
      if (windowsAccessibility) {
        setState(
          () => _refreshSearchSemantics(
            skippedFrom: target,
            skippedCount: delta > 0 ? _items.length - target : target + 1,
          ),
        );
      }
      return;
    }
    // A disabled tail should still let Page Down reach the last enabled row.
    for (var i = target - delta; (i - _index) * delta > 0; i -= delta) {
      if (_enabled(_items[i])) {
        _highlight(i, scroll: true);
        return;
      }
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_open || !_scroll.hasClients || _index < 0) return;
      final position = _scroll.position;
      final top = _index * _rowHeight;
      final bottom = top + _rowHeight - position.viewportDimension;
      if (top < position.pixels || bottom > position.pixels) {
        final offset = top < position.pixels ? top : bottom;
        _scroll.jumpTo(offset.clamp(0, position.maxScrollExtent));
      }
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_editable) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final enter =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter;
    if (!_open) {
      if (enter ||
          key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.arrowDown) {
        if (event is KeyDownEvent) _show();
      } else if (_clearable && key == LogicalKeyboardKey.delete) {
        _clear();
      } else {
        return KeyEventResult.ignored;
      }
    } else if (_composing) {
      return KeyEventResult.skipRemainingHandlers;
    } else if (key == LogicalKeyboardKey.tab) {
      final backwards = keyboard.isShiftPressed;
      _close();
      // Traverse from the entry, never from the floating search field.
      scheduleMicrotask(() {
        if (mounted && _entry.hasPrimaryFocus) {
          backwards ? _entry.previousFocus() : _entry.nextFocus();
        }
      });
    } else if (key == LogicalKeyboardKey.escape) {
      _close();
    } else if (enter) {
      if (event is KeyDownEvent) _submit();
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      _move(key == LogicalKeyboardKey.arrowDown ? 1 : -1);
    } else if (key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.pageUp) {
      _move(key == LogicalKeyboardKey.pageDown ? 1 : -1, page: true);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  double get _rowHeight {
    final textSize = MediaQuery.textScalerOf(
      context,
    ).scale(_theme.body.fontSize ?? 14);
    return math.max(
      (widget.density ?? _theme.density).height,
      (textSize * (_theme.body.height ?? 1.4)).ceilToDouble() + 2 * _theme.unit,
    );
  }

  Widget _buildOverlay(BuildContext context, OverlayChildLayoutInfo info) {
    final anchor = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    final media = MediaQuery.of(context);
    final bounds = EdgeInsets.fromLTRB(
      media.padding.left + 6,
      media.padding.top + 6,
      media.padding.right + 6,
      math.max(media.padding.bottom, media.viewInsets.bottom) + 6,
    ).deflateRect(Offset.zero & info.overlaySize);
    if (!anchor.overlaps(bounds) ||
        bounds.isEmpty ||
        !isAnchorVisible(_entry.context?.findRenderObject())) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close(restore: false);
      });
      return const SizedBox.shrink();
    }
    final layout = PopupLayout(
      anchor: anchor,
      bounds: bounds,
      gap: _theme.unit,
      // Prefer below if at least four options and the search box fit.
      preferredHeight: _rowHeight * 5 + _theme.unit * 4 + 1,
    );
    return CustomSingleChildLayout(
      delegate: layout,
      child: TapRegion(
        groupId: this,
        child: _popup(context, above: layout.opensAbove),
      ),
    );
  }

  Widget _buildAnchor(BuildContext context) => TapRegion(
    groupId: this,
    onTapOutside: _open ? (_) => _close(restore: false) : null,
    child: Focus(
      focusNode: _entry,
      // The trigger owns focus semantics. A second focusable group makes
      // Narrator announce an unnamed group when closing the overlay.
      includeSemantics: false,
      canRequestFocus: widget.enabled,
      onKeyEvent: _onKey,
      onFocusChange: (value) => setState(() => _focused = value),
      child: _trigger(context),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: theme.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: theme.colors.muted,
            ),
          ),
        ),
        SizedBox(height: theme.unit * 1.5),
        OverlayPortal.overlayChildLayoutBuilder(
          controller: _portal,
          overlayChildBuilder: _content.buildPopup,
          child: Builder(builder: _content.buildAnchor),
        ),
      ],
    );
  }
}
