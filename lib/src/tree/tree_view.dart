part of 'wb_tree.dart';

String _windowsNodeLabel(
  String label,
  WbTreeNodeState state,
  WbStrings strings,
) {
  return [
    label,
    if (state.selected) strings.selected,
    if (state.hasChildren)
      state.expanded ? strings.expanded : strings.collapsed,
    if (state.expanded && state.hasError)
      '${strings.branchError} · ${strings.retry}'
    else if (state.expanded && state.isLoading)
      strings.loading
    else if (state.expanded && state.isEmpty)
      strings.emptyFolder,
  ].join(', ');
}

class _TreeRow extends StatefulWidget {
  const _TreeRow({
    super.key,
    required this.label,
    required this.state,
    required this.status,
    required this.strings,
    required this.activate,
    this.onMenu,
    this.child,
  });

  final String label;
  final WbTreeNodeState state;
  final bool status;
  final WbStrings strings;
  final VoidCallback activate;
  final ValueChanged<Offset>? onMenu;
  final Widget? child;

  @override
  State<_TreeRow> createState() => _TreeRowState();
}

class _TreeRowState extends State<_TreeRow> {
  bool _hovered = false;
  late final _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = WbTheme.of(context);
    final colors = theme.colors;
    final state = widget.state;
    final status = widget.status;
    final strings = widget.strings;
    final selected = !status && state.selected;
    final focused = !status && state.active;
    final interactive = state.enabled && (!status || state.hasError);
    final folder = !status && state.hasChildren;
    final color = !state.enabled
        ? colors.muted
        : status
        ? state.hasError
              ? colors.error
              : colors.muted
        : selected
        ? colors.accent
        : colors.foreground;
    final message = state.hasError
        ? '${strings.branchError} · ${strings.retry}'
        : state.isLoading
        ? strings.loading
        : strings.emptyFolder;
    final style = (status ? theme.caption : theme.body).copyWith(
      color: color,
      fontWeight: selected ? FontWeight.w600 : null,
    );
    final label = status
        ? '${widget.label}, $message'
        : nativeWindows
        ? _windowsNodeLabel(widget.label, state, strings)
        : widget.label;
    return Semantics(
      key: nativeWindows && focused ? ValueKey(label) : null,
      container: true,
      excludeSemantics: true,
      label: label,
      enabled: state.enabled,
      focusable: !status && state.enabled,
      focused: focused,
      selected: !status && !folder ? selected : null,
      expanded: folder ? state.expanded : null,
      liveRegion: status && !nativeWindows,
      button: status && state.hasError,
      onTap: interactive ? widget.activate : null,
      onExpand: interactive && folder && !state.expanded
          ? widget.activate
          : null,
      onCollapse: interactive && folder && state.expanded
          ? widget.activate
          : null,
      child: MouseRegion(
        key: nativeWindows ? _contentKey : null,
        cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onSecondaryTapUp: widget.onMenu == null
              ? null
              : (d) => widget.onMenu!(d.globalPosition),
          onLongPressStart: widget.onMenu == null
              ? null
              : (d) => widget.onMenu!(d.globalPosition),
          behavior: HitTestBehavior.opaque,
          onTap: interactive ? widget.activate : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected
                  ? colors.highlight
                  : _hovered && interactive
                  ? colors.accent.withValues(alpha: .07)
                  : null,
              borderRadius: BorderRadius.circular(theme.radius),
              border: focused
                  ? Border.all(color: colors.accent, width: 1.5)
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Leave room for a label even in deeply nested narrow panes.
                final step = math.min(4 * theme.unit, constraints.maxWidth / 6);
                final indent = math.min(
                  (state.depth + (status ? 1 : 0)) * step,
                  constraints.maxWidth * .38,
                );
                return Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: indent + step * .45,
                    end: step * .5,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: step,
                        child: folder
                            ? Center(
                                child: CustomPaint(
                                  size: Size.square(step * .85),
                                  painter: _TreeMark(
                                    colors.muted,
                                    state.expanded ? _Mark.down : _Mark.right,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      SizedBox(width: step * .3),
                      Expanded(
                        child: IgnorePointer(
                          child: DefaultTextStyle(
                            style: DefaultTextStyle.of(
                              context,
                            ).style.merge(style),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            child:
                                widget.child ??
                                Text(status ? message : widget.label),
                          ),
                        ),
                      ),
                      if (selected)
                        CustomPaint(
                          size: Size.square(step),
                          painter: _TreeMark(color, _Mark.check),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

enum _Mark { right, down, check }

class _TreeMark extends CustomPainter {
  const _TreeMark(this.color, this.mark);
  final Color color;
  final _Mark mark;

  @override
  void paint(Canvas canvas, Size size) {
    final path = switch (mark) {
      _Mark.right =>
        Path()
          ..moveTo(5, 3)
          ..lineTo(10, 8)
          ..lineTo(5, 13),
      _Mark.down =>
        Path()
          ..moveTo(3, 5)
          ..lineTo(8, 10)
          ..lineTo(13, 5),
      _Mark.check =>
        Path()
          ..moveTo(3, 8)
          ..lineTo(6.5, 11.5)
          ..lineTo(13, 4.5),
    };
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TreeMark oldDelegate) =>
      mark != oldDelegate.mark || color != oldDelegate.color;
}
