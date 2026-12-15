import 'package:flutter/widgets.dart';

import '../interaction/kit_ui.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';
import 'wb_split_view.dart';

/// A versioned, serializable, two-group layout. Unknown IDs are dropped and new
/// panels are appended to the second group when restoring a saved layout.
@immutable
class WbDockState {
  factory WbDockState({
    required Iterable<String> first,
    required Iterable<String> second,
    String? activeFirst,
    String? activeSecond,
    double ratio = .36,
    WbSplitSide? collapsed,
  }) {
    final a = List<String>.unmodifiable(first),
        b = List<String>.unmodifiable(second);
    if ({...a, ...b}.length != a.length + b.length) {
      throw ArgumentError('Duplicate panel ID');
    }
    return WbDockState._(
      a,
      b,
      a.contains(activeFirst) ? activeFirst : a.firstOrNull,
      b.contains(activeSecond) ? activeSecond : b.firstOrNull,
      ratio.isFinite ? ratio.clamp(0.0, 1.0) : .36,
      // Never hide the last nonempty group after restoring an old layout.
      (collapsed == WbSplitSide.first && b.isEmpty ||
              collapsed == WbSplitSide.second && a.isEmpty)
          ? null
          : collapsed,
    );
  }
  const WbDockState._(
    this.first,
    this.second,
    this.activeFirst,
    this.activeSecond,
    this.ratio,
    this.collapsed,
  );
  final List<String> first, second;
  final String? activeFirst, activeSecond;
  final double ratio;
  final WbSplitSide? collapsed;

  Map<String, Object?> toJson() => {
    'version': 1,
    'first': first,
    'second': second,
    'activeFirst': activeFirst,
    'activeSecond': activeSecond,
    'ratio': ratio,
    'collapsed': collapsed?.name,
  };

  factory WbDockState.restore(
    Map<String, Object?> json,
    Iterable<String> panelIds,
  ) {
    final ids = panelIds.toSet();
    if (json['version'] != 1 ||
        json['first'] is! List ||
        json['second'] is! List) {
      return WbDockState(first: ids.take(1), second: ids.skip(1));
    }
    List<String> read(String field) => (json[field]! as List<Object?>)
        .whereType<String>()
        .where(ids.remove)
        .toList();
    final a = read('first'), b = read('second');
    b.addAll(ids);
    return WbDockState(
      first: a,
      second: b,
      activeFirst: json['activeFirst'] is String
          ? json['activeFirst']! as String
          : null,
      activeSecond: json['activeSecond'] is String
          ? json['activeSecond']! as String
          : null,
      ratio: (json['ratio'] is num ? (json['ratio']! as num).toDouble() : .36),
      collapsed: WbSplitSide.values
          .where((v) => v.name == json['collapsed'])
          .firstOrNull,
    );
  }

  WbDockState resize(double value) => WbDockState(
    first: first,
    second: second,
    activeFirst: activeFirst,
    activeSecond: activeSecond,
    ratio: value,
    collapsed: collapsed,
  );
  WbDockState collapse(WbSplitSide? side) => WbDockState(
    first: first,
    second: second,
    activeFirst: activeFirst,
    activeSecond: activeSecond,
    ratio: ratio,
    collapsed: side,
  );
  WbDockState activate(String id) => WbDockState(
    first: first,
    second: second,
    activeFirst: first.contains(id) ? id : activeFirst,
    activeSecond: second.contains(id) ? id : activeSecond,
    ratio: ratio,
    collapsed:
        (collapsed == WbSplitSide.first && first.contains(id) ||
            collapsed == WbSplitSide.second && second.contains(id))
        ? null
        : collapsed,
  );

  WbDockState move(String id, WbSplitSide side, {String? before}) {
    if (!first.contains(id) && !second.contains(id) || before == id) {
      return this;
    }
    final a = [...first]..remove(id);
    final b = [...second]..remove(id);
    final target = side == WbSplitSide.first ? a : b;
    target.insert(
      target.contains(before) ? target.indexOf(before!) : target.length,
      id,
    );
    return WbDockState(
      first: a,
      second: b,
      activeFirst: activeFirst,
      activeSecond: activeSecond,
      ratio: ratio,
    ).activate(id);
  }
}

/// Tab content is kept mounted when changing group or active tab.
class WbDockPanel {
  const WbDockPanel({
    required this.id,
    required this.label,
    required this.child,
  });
  final String id, label;
  final Widget child;
}

typedef _Drag = ({Object owner, String id});

class WbDockLayout extends StatefulWidget {
  const WbDockLayout({
    super.key,
    required this.panels,
    required this.layout,
    required this.onChanged,
    this.axis = Axis.horizontal,
    this.minFirst = 180,
    this.minSecond = 240,
    this.moveLabel,
  });
  final List<WbDockPanel> panels;
  final WbDockState layout;
  final ValueChanged<WbDockState> onChanged;
  final Axis axis;
  final double minFirst, minSecond;
  final String? moveLabel;
  @override
  State<WbDockLayout> createState() => _DockState();
}

class _DockState extends State<WbDockLayout> {
  final _keys = <String, GlobalKey>{};
  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context), c = t.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final panels = {for (final panel in widget.panels) panel.id: panel};
    assert(panels.length == widget.panels.length, 'Duplicate panel ID');
    _keys.removeWhere((key, _) => !panels.containsKey(key));
    final state = WbDockState.restore(widget.layout.toJson(), panels.keys);
    void update(WbDockState next) => widget.onChanged(next);
    Widget section(WbSplitSide side) {
      final left = side == WbSplitSide.first;
      final ids = left ? state.first : state.second;
      final active = left ? state.activeFirst : state.activeSecond;
      Widget drop(Widget child, [String? before]) => DragTarget<_Drag>(
        onWillAcceptWithDetails: (d) =>
            d.data.owner == this &&
            panels.containsKey(d.data.id) &&
            d.data.id != before,
        onAcceptWithDetails: (d) =>
            update(state.move(d.data.id, side, before: before)),
        builder: (context, items, _) => Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            if (items.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.accent.withValues(alpha: .12),
                      border: Border.all(color: c.accent, width: 2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
      return drop(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.canvas,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      primary: false,
                      child: Row(
                        children: [
                          for (final id in ids)
                            drop(
                              Draggable<_Drag>(
                                data: (owner: this, id: id),
                                feedback: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: c.highlight,
                                    borderRadius: BorderRadius.circular(
                                      t.radius,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Text(
                                      panels[id]!.label,
                                      style: t.body.copyWith(color: c.accent),
                                    ),
                                  ),
                                ),
                                child: KitButton(
                                  panels[id]!.label,
                                  () => update(state.activate(id)),
                                  selected: id == active,
                                  child: Text(
                                    panels[id]!.label,
                                    style: t.body.copyWith(
                                      fontWeight: id == active
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: id == active ? c.accent : c.muted,
                                    ),
                                  ),
                                ),
                              ),
                              id,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (active != null)
                    KitButton(
                      widget.moveLabel ??
                          '${WbStrings.of(context).movePanel} · ${panels[active]!.label}',
                      () => update(
                        state.move(
                          active,
                          left ? WbSplitSide.second : WbSplitSide.first,
                        ),
                      ),
                      child: Text(
                        widget.axis == Axis.horizontal
                            ? (left != rtl ? '→' : '←')
                            : (left ? '↓' : '↑'),
                        style: t.title.copyWith(color: c.muted),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: active == null
                  ? Center(
                      child: Text(
                        WbStrings.of(context).empty,
                        style: t.caption.copyWith(color: c.muted),
                      ),
                    )
                  : IndexedStack(
                      index: ids.indexOf(active),
                      sizing: StackFit.expand,
                      children: [
                        for (final id in ids)
                          KeyedSubtree(
                            key: _keys.putIfAbsent(id, () => GlobalKey()),
                            child: ExcludeFocus(
                              excluding: id != active,
                              child: panels[id]!.child,
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      );
    }

    return WbSplitView(
      first: section(WbSplitSide.first),
      second: section(WbSplitSide.second),
      ratio: state.ratio,
      axis: widget.axis,
      minFirst: widget.minFirst,
      minSecond: widget.minSecond,
      collapsed: state.collapsed,
      onCollapsedChanged: (v) => update(state.collapse(v)),
      onChanged: (v) => update(state.resize(v)),
    );
  }
}
