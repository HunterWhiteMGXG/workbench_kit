import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';

enum WbSplitSide { first, second }

/// Two panes in a bounded box. The ratio excludes the divider. The host keeps
/// the preferred ratio across smaller windows, collapse and restoration.
class WbSplitView extends StatefulWidget {
  const WbSplitView({
    super.key,
    required this.first,
    required this.second,
    required this.ratio,
    required this.onChanged,
    this.axis = Axis.horizontal,
    this.minFirst = 100,
    this.minSecond = 100,
    this.collapsed,
    this.onCollapsedChanged,
    this.collapseSide = WbSplitSide.first,
    this.label,
    this.step = 16,
  }) : assert(ratio >= 0 && ratio <= 1),
       assert(minFirst >= 0 && minSecond >= 0 && step > 0);
  final Widget first, second;
  final double ratio, minFirst, minSecond, step;
  final ValueChanged<double> onChanged;
  final Axis axis;
  final WbSplitSide? collapsed;
  final WbSplitSide collapseSide;
  final ValueChanged<WbSplitSide?>? onCollapsedChanged;
  final String? label;
  @override
  State<WbSplitView> createState() => _SplitState();
}

class _SplitState extends State<WbSplitView> {
  bool focused = false, hover = false;
  final handle = FocusNode(debugLabel: 'WbSplit divider');
  double? drag;
  @override
  void dispose() {
    handle.dispose();
    super.dispose();
  }

  void toggle() => widget.onCollapsedChanged?.call(
    widget.collapsed == null ? widget.collapseSide : null,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final horizontal = widget.axis == Axis.horizontal;
      final rtl = horizontal && Directionality.of(context) == TextDirection.rtl;
      final direction = rtl ? -1.0 : 1.0;
      final size = horizontal ? box.maxWidth : box.maxHeight;
      assert(
        box.hasBoundedHeight && box.hasBoundedWidth,
        'WbSplitView needs a bounded size.',
      );
      final divider = math.min(10.0, size);
      final available = size - divider;
      final minimum = widget.minFirst + widget.minSecond;
      final lower = available < minimum
          ? available * widget.minFirst / minimum
          : widget.minFirst;
      final upper = available < minimum
          ? lower
          : math.max(lower, available - widget.minSecond);
      final normal = (available * widget.ratio).clamp(lower, upper);
      final first = switch (widget.collapsed) {
        WbSplitSide.first => 0.0,
        WbSplitSide.second => available,
        null => normal,
      };
      final c = WbTheme.of(context).colors;
      final adjust = widget.collapsed == null && available > 0 && upper > lower;
      void setSize(double value) {
        if (!adjust || value.clamp(lower, upper) == first) return;
        final next = value.clamp(lower, upper) / available;
        if ((next - widget.ratio).abs() > .000001) widget.onChanged(next);
      }

      void start(DragStartDetails details) {
        handle.requestFocus();
        drag = first;
      }

      void update(DragUpdateDetails details) {
        drag = ((drag ?? first) + direction * (details.primaryDelta ?? 0))
            .clamp(lower, upper);
        setSize(drag!);
      }

      void end(DragEndDetails details) => setState(() => drag = null);
      final bar = Semantics(
        label: widget.label ?? WbStrings.of(context).resize,
        slider: true,
        value: '${(100 * first / math.max(1, available)).round()}%',
        increasedValue: adjust && first < upper
            ? '${(100 * (first + widget.step).clamp(lower, upper) / available).round()}%'
            : null,
        decreasedValue: adjust && first > lower
            ? '${(100 * (first - widget.step).clamp(lower, upper) / available).round()}%'
            : null,
        onIncrease: adjust && first < upper
            ? () => setSize(first + widget.step)
            : null,
        onDecrease: adjust && first > lower
            ? () => setSize(first - widget.step)
            : null,
        onTap: widget.onCollapsedChanged == null ? null : toggle,
        child: Focus(
          focusNode: handle,
          onFocusChange: (v) => setState(() => focused = v),
          onKeyEvent: (_, e) {
            final k = e.logicalKey;
            if (e is KeyUpEvent) return KeyEventResult.ignored;
            if ((isEnter(k) || k == LogicalKeyboardKey.space) &&
                widget.onCollapsedChanged != null) {
              if (e is KeyDownEvent) toggle();
            } else if (adjust &&
                k ==
                    (horizontal
                        ? LogicalKeyboardKey.arrowLeft
                        : LogicalKeyboardKey.arrowUp)) {
              setSize(first - direction * widget.step);
            } else if (adjust &&
                k ==
                    (horizontal
                        ? LogicalKeyboardKey.arrowRight
                        : LogicalKeyboardKey.arrowDown)) {
              setSize(first + direction * widget.step);
            } else if (adjust &&
                (k == LogicalKeyboardKey.home || k == LogicalKeyboardKey.end)) {
              setSize(k == LogicalKeyboardKey.home ? lower : upper);
            } else {
              return KeyEventResult.ignored;
            }
            return KeyEventResult.handled;
          },
          child: MouseRegion(
            onEnter: (_) => setState(() => hover = true),
            onExit: (_) => setState(() => hover = false),
            cursor: widget.collapsed != null
                ? SystemMouseCursors.click
                : horizontal
                ? SystemMouseCursors.resizeColumn
                : SystemMouseCursors.resizeRow,
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTap: () {
                handle.requestFocus();
                if (widget.collapsed != null) toggle();
              },
              onDoubleTap:
                  widget.onCollapsedChanged != null && widget.collapsed == null
                  ? toggle
                  : null,
              onHorizontalDragStart: horizontal && adjust ? start : null,
              onHorizontalDragUpdate: horizontal && adjust ? update : null,
              onHorizontalDragEnd: horizontal && adjust ? end : null,
              onHorizontalDragCancel: horizontal && adjust
                  ? () => drag = null
                  : null,
              onVerticalDragStart: !horizontal && adjust ? start : null,
              onVerticalDragUpdate: !horizontal && adjust ? update : null,
              onVerticalDragEnd: !horizontal && adjust ? end : null,
              onVerticalDragCancel: !horizontal && adjust
                  ? () => drag = null
                  : null,
              child: ColoredBox(
                color: focused || hover ? c.highlight : c.canvas,
                child: Center(
                  child: Container(
                    width: horizontal ? 3 : 32,
                    height: horizontal ? 32 : 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: hover || focused || widget.collapsed != null
                          ? c.accent
                          : c.border,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Widget place(double offset, double length, Widget child) => Positioned(
        left: horizontal ? (rtl ? size - offset - length : offset) : 0,
        top: horizontal ? 0 : offset,
        width: horizontal ? length : box.maxWidth,
        height: horizontal ? box.maxHeight : length,
        child: child,
      );
      return Stack(
        children: [
          place(
            0,
            first == 0 ? available : first,
            Visibility(
              visible: first > 0,
              maintainState: true,
              child: widget.first,
            ),
          ),
          place(first, divider, bar),
          place(
            first < available ? first + divider : 0,
            first < available ? available - first : available,
            Visibility(
              visible: first < available,
              maintainState: true,
              child: widget.second,
            ),
          ),
        ],
      );
    },
  );
  bool isEnter(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;
}
