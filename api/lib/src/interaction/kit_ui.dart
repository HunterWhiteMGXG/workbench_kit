import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/wb_theme.dart';
import 'composition.dart' if (dart.library.js_interop) 'composition_web.dart';

bool isConfirm(LogicalKeyboardKey key) =>
    key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;

/// Lightweight action used by the SDK-only controls.
class KitButton extends StatefulWidget {
  const KitButton(
    this.label,
    this.onTap, {
    super.key,
    this.primary = false,
    this.selected = false,
    this.compact = false,
    this.expanded,
    this.child,
  });
  final String label;
  final VoidCallback? onTap;
  final bool primary, selected, compact;
  final bool? expanded;
  final Widget? child;
  @override
  State<KitButton> createState() => _KitButtonState();
}

class _KitButtonState extends State<KitButton> {
  bool hover = false;
  bool focused = false;
  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context);
    final c = t.colors;
    final enabled = widget.onTap != null;
    return Semantics(
      container: true,
      label: widget.label,
      button: true,
      expanded: widget.expanded,
      enabled: enabled,
      focused: focused,
      selected: widget.selected ? true : null,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Focus(
        canRequestFocus: enabled,
        onFocusChange: (v) => setState(() => focused = v),
        onKeyEvent: (_, e) {
          if (enabled &&
              (isConfirm(e.logicalKey) ||
                  e.logicalKey == LogicalKeyboardKey.space)) {
            if (e is KeyDownEvent) widget.onTap!();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => hover = true),
          onExit: (_) => setState(() => hover = false),
          child: GestureDetector(
            onTap: widget.onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 6 : 12,
                vertical: widget.compact ? 4 : 7,
              ),
              decoration: BoxDecoration(
                color: widget.primary && enabled
                    ? c.accent
                    : widget.selected || (hover && enabled)
                    ? c.highlight
                    : null,
                border: Border.all(
                  color: focused ? c.accent : const Color(0x00000000),
                ),
                borderRadius: BorderRadius.circular(t.radius),
              ),
              child:
                  widget.child ??
                  Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.body.copyWith(
                      color: !enabled
                          ? c.muted
                          : widget.primary
                          ? c.surface
                          : c.accent,
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the text selection across host rebuilds and respects IME composition.
class KitInput extends StatefulWidget {
  const KitInput({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
    this.onKey,
    this.hint,
    this.selectAll = false,
  });
  final String label, value;
  final String? hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final KeyEventResult Function(KeyEvent)? onKey;
  final bool autofocus, enabled, selectAll;
  @override
  State<KitInput> createState() => _KitInputState();
}

class _KitInputState extends State<KitInput> {
  late final _text = TextEditingController(text: widget.value);
  final _focus = FocusNode();
  VoidCallback? _stop;
  bool _platformComposing = false;
  bool _wasComposing = false;
  late String _reported;
  void _report(String text) {
    if (!widget.enabled || _composing || text == _reported) return;
    _reported = text;
    widget.onChanged(text);
  }

  bool _justCommitted = false;
  bool get _composing =>
      _platformComposing ||
      (_text.value.isComposingRangeValid && !_text.value.composing.isCollapsed);
  @override
  void initState() {
    super.initState();
    _reported = widget.value;
    _focus.addListener(_focusChanged);
    _text.addListener(_compositionChanged);
    _requestInitialFocus();
    if (widget.selectAll) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    }
  }

  // EditableText.autofocus only applies in an otherwise unfocused scope.
  // An inline editor replaces the currently focused cell in the same scope.
  void _requestInitialFocus() {
    if (!widget.autofocus || !widget.enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.autofocus &&
          widget.enabled &&
          _focus.canRequestFocus &&
          ModalRoute.isCurrentOf(context) != false) {
        _focus.requestFocus();
      }
    });
  }

  void _focusChanged() {
    _stop?.call();
    _stop = null;
    _platformComposing = false;
    if (_focus.hasFocus) {
      _stop = watchComposition((active) {
        _platformComposing = active;
        _compositionChanged();
      });
    }
    setState(() {});
  }

  void _compositionChanged() {
    if (_wasComposing && !_composing) {
      // Clearing only the composing range does not fire EditableText.onChanged.
      // Wait for any final edit in this event and report its value once.
      scheduleMicrotask(() {
        if (mounted) _report(_text.text);
      });
      _justCommitted = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _justCommitted = false,
      );
    }
    _wasComposing = _composing;
  }

  @override
  void didUpdateWidget(KitInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _reported = widget.value;
    if (widget.value != oldWidget.value && _text.text != widget.value) {
      _text.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    if (!widget.enabled && _focus.hasFocus) _focus.unfocus();
    if (!oldWidget.enabled || !oldWidget.autofocus) {
      _requestInitialFocus();
    }
  }

  @override
  void dispose() {
    _stop?.call();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context);
    final c = t.colors;
    return MergeSemantics(
      child: Semantics(
        label: widget.label,
        enabled: widget.enabled,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? _focus.requestFocus : null,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: t.unit * 2,
              vertical: t.unit,
            ),
            constraints: BoxConstraints(minHeight: t.density.height),
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: widget.enabled ? c.surface : c.canvas,
              border: Border.all(color: _focus.hasFocus ? c.accent : c.border),
              borderRadius: BorderRadius.circular(t.radius),
            ),
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                if (widget.hint != null && _text.text.isEmpty)
                  ExcludeSemantics(
                    child: IgnorePointer(
                      child: Text(
                        widget.hint!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body.copyWith(color: c.muted),
                      ),
                    ),
                  ),
                Focus(
                  canRequestFocus: false,
                  descendantsAreFocusable: widget.enabled,
                  includeSemantics: false,
                  onKeyEvent: (_, e) {
                    if (_composing || _justCommitted) {
                      return KeyEventResult.skipRemainingHandlers;
                    }
                    if (widget.onSubmitted != null && isConfirm(e.logicalKey)) {
                      if (e is KeyDownEvent) widget.onSubmitted!.call();
                      return KeyEventResult.handled;
                    }
                    return widget.onKey?.call(e) ?? KeyEventResult.ignored;
                  },
                  child: EditableText(
                    controller: _text,
                    focusNode: _focus,
                    readOnly: !widget.enabled,
                    autocorrect: false,
                    style: DefaultTextStyle.of(
                      context,
                    ).style.merge(t.body).copyWith(color: c.foreground),
                    cursorColor: c.accent,
                    backgroundCursorColor: c.muted,
                    selectionColor: c.accent.withValues(alpha: .2),
                    onChanged: (text) {
                      // Hints must follow the visible draft, even before commit.
                      if (widget.hint != null) setState(() {});
                      _report(text);
                    },
                    onEditingComplete: () {},
                    onSubmitted: (_) {
                      if (!_composing && !_justCommitted) {
                        widget.onSubmitted?.call();
                      }
                    },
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

/// Tracks only this host's routes so disposal never pops an unrelated page.
class KitDialogs {
  final _routes = <Route<dynamic>>{};

  void dispose() {
    for (final route in _routes) {
      // Disposal can happen while the Navigator is rebuilding or locked.
      scheduleMicrotask(() {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    _routes.clear();
  }

  Future<R?> show<R>(
    BuildContext context, {
    required String label,
    required Widget child,
    double width = 420,
    Offset? position,
    bool dismissible = true,
  }) {
    final theme = WbTheme.of(context);
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(theme.body).copyWith(color: theme.colors.foreground);
    final nav = Navigator.of(context);
    final box = nav.overlay!.context.findRenderObject()! as RenderBox;
    final anchor = position == null ? null : box.globalToLocal(position);
    final route = RawDialogRoute<R>(
      barrierDismissible: dismissible,
      barrierLabel: label,
      transitionDuration: Duration.zero,
      barrierColor: anchor == null
          ? const Color(0x550c1628)
          : const Color(0x00000000),
      pageBuilder: (ctx, _, _) => WbTheme(
        data: theme,
        child: DefaultTextStyle(
          style: style,
          child: Padding(
            padding: MediaQuery.viewInsetsOf(ctx) + const EdgeInsets.all(8),
            child: CustomSingleChildLayout(
              delegate: _Placement(
                width,
                anchor == null ? null : anchor - const Offset(8, 8),
              ),
              child: Semantics(
                scopesRoute: true,
                namesRoute: true,
                label: label,
                explicitChildNodes: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colors.border),
                    color: theme.colors.surface,
                    borderRadius: BorderRadius.circular(theme.popupRadius),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26081222),
                        blurRadius: 30,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _routes.add(route);
    return nav.push(route).whenComplete(() => _routes.remove(route));
  }
}

class _Placement extends SingleChildLayoutDelegate {
  _Placement(this.width, this.anchor);
  final double width;
  final Offset? anchor;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: math.min(width, constraints.maxWidth),
      ).enforce(constraints.loosen());

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = math.max(0.0, size.width - childSize.width);
    final y = math.max(0.0, size.height - childSize.height);
    return anchor == null
        ? Offset(x / 2, y * .32)
        : Offset(anchor!.dx.clamp(0.0, x), anchor!.dy.clamp(0.0, y));
  }

  @override
  bool shouldRelayout(_Placement old) =>
      width != old.width || anchor != old.anchor;
}
