import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// The overlay may be larger than the viewport containing the trigger.
bool isAnchorVisible(RenderObject? anchor) {
  if (anchor == null || !anchor.attached) return false;
  Rect visible = MatrixUtils.transformRect(
    anchor.getTransformTo(null),
    anchor.paintBounds,
  );
  for (
    var viewport = RenderAbstractViewport.maybeOf(anchor.parent);
    viewport != null;
    viewport = RenderAbstractViewport.maybeOf(viewport.parent)
  ) {
    final clip = MatrixUtils.transformRect(
      viewport.getTransformTo(null),
      viewport.paintBounds,
    );
    visible = visible.intersect(clip);
    if (visible.isEmpty) return false;
  }
  return !visible.isEmpty;
}

/// Places a popup inside the usable overlay. Prefer below when both sides fit.
class PopupLayout extends SingleChildLayoutDelegate {
  const PopupLayout({
    required this.anchor,
    required this.bounds,
    required this.gap,
    required this.preferredHeight,
  });

  final Rect anchor;
  final Rect bounds;
  final double gap;
  final double preferredHeight;

  double get _above => anchor.top - bounds.top - gap;
  double get _below => bounds.bottom - anchor.bottom - gap;

  // Anchor the search box to the field, even when an async result changes
  // the menu from one line to a full list or back.
  bool get opensAbove => _below < preferredHeight && _above > _below;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = math.min(math.max(200.0, anchor.width), bounds.width);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: math.max(0, opensAbove ? _above : _below),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final dx = anchor.left.clamp(
      bounds.left,
      math.max(bounds.left, bounds.right - childSize.width),
    );
    return Offset(
      dx.toDouble(),
      opensAbove ? anchor.top - gap - childSize.height : anchor.bottom + gap,
    );
  }

  @override
  bool shouldRelayout(PopupLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      bounds != oldDelegate.bounds ||
      gap != oldDelegate.gap ||
      preferredHeight != oldDelegate.preferredHeight;
}
