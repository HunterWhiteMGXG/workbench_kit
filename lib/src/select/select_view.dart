part of 'wb_select.dart';

extension _SelectView<T extends Object, K extends Object>
    on _WbSelectState<T, K> {
  Widget _trigger(BuildContext context) {
    final config = _config;
    final value = config.value;
    final theme = _theme;
    final colors = theme.colors;
    final focused = _focused || _open;
    final accent = focused
        ? colors.accent
        : (_hover && _editable ? colors.muted : colors.border);
    final label = value == null ? _strings.placeholder : config.labelOf(value);
    final fg = value == null || !config.enabled
        ? colors.muted
        : colors.foreground;
    void toggle() => _open ? _close() : _show();

    return MouseRegion(
      cursor: _editable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: AnimatedContainer(
        duration: theme.motionOf(context),
        constraints: BoxConstraints(minHeight: _rowHeight),
        decoration: BoxDecoration(
          border: Border.all(color: accent),
          borderRadius: BorderRadius.circular(theme.radius),
          color: config.enabled ? colors.surface : colors.canvas,
          boxShadow: focused
              ? [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: .22),
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: [
              Semantics(
                label: config.label,
                value: label,
                hint: config.readOnly ? _strings.readOnly : null,
                button: true,
                enabled: _editable,
                expanded: _open,
                focusable: config.enabled,
                focused: _focused,
                onTap: _editable ? toggle : null,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _editable ? toggle : null,
                  child: Container(
                    constraints: BoxConstraints(minHeight: _rowHeight - 2),
                    padding: EdgeInsets.symmetric(horizontal: theme.unit * 2.5),
                    child: Row(
                      children: [
                        Expanded(
                          child: _content(
                            style: theme.body.copyWith(color: fg),
                            label: label,
                            child: value == null
                                ? null
                                : config.valueBuilder?.call(context, value),
                          ),
                        ),
                        if (_clearable) const SizedBox(width: 30),
                        SizedBox(width: theme.unit * 1.5),
                        _Symbol(_open ? _Shape.up : _Shape.down, colors.muted),
                      ],
                    ),
                  ),
                ),
              ),
              if (_clearable)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 16 + theme.unit * 4),
                  child: Semantics(
                    button: true,
                    label: _strings.clear,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _clear,
                      child: SizedBox(
                        height: _rowHeight - 2,
                        width: 30,
                        child: Center(
                          child: _Symbol(_Shape.clear, colors.muted),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content({
    required TextStyle style,
    required String label,
    Widget? child,
  }) => DefaultTextStyle.merge(
    style: style,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    child: child == null
        ? Text(label)
        : ExcludeFocus(child: IgnorePointer(child: child)),
  );

  // When a popup flips, Flutter Web otherwise reorders the semantics DOM
  // by screen position. Moving the active input's ancestor blurs the editor.
  Widget _popupSection(double order, Widget child) => kIsWeb
      ? Semantics(container: true, sortKey: OrdinalSortKey(order), child: child)
      : child;

  Widget _popup(BuildContext context, {required bool above}) {
    final theme = _theme;
    final colors = theme.colors;
    final extent = _rowHeight;
    final radius = BorderRadius.circular(theme.popupRadius);
    final hasItems = _phase == _Phase.ready && _items.isNotEmpty;
    final searchHeight = extent + 2 * theme.unit;
    final bodyHeight = hasItems
        ? extent * math.min(_items.length, 6)
        : extent * 1.5;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x190B1936),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x0A0B1936),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: radius,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: SizedBox(
            height: searchHeight + bodyHeight + 1 + theme.unit * 2,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final available = constraints.maxHeight;
                final header = math.min(searchHeight, available * .6);
                return Column(
                  verticalDirection: above
                      ? VerticalDirection.up
                      : VerticalDirection.down,
                  children: [
                    SizedBox(
                      height: header,
                      child: _popupSection(0, _searchBox(context)),
                    ),
                    if (available >= 3)
                      SizedBox(
                        height: 1,
                        child: ColoredBox(
                          color: colors.border,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    Expanded(
                      child: _popupSection(
                        1,
                        Padding(
                          padding: EdgeInsets.all(theme.unit),
                          child: hasItems
                              ? ListView.builder(
                                  controller: _scroll,
                                  primary: false,
                                  itemExtent: extent,
                                  padding: EdgeInsets.zero,
                                  itemCount: _items.length,
                                  itemBuilder: _option,
                                )
                              : _message(),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String get _statusLabel {
    switch (_phase) {
      case _Phase.composing:
        return '';
      case _Phase.loading:
        return _strings.loading;
      case _Phase.failed:
        return '${_strings.error} · ${_strings.retry}';
      case _Phase.ready:
        if (_items.isEmpty) return _strings.empty;
        if (_index < 0) return _strings.unavailable;
        final item = _items[_index];
        final selected = _config.idOf(item) == _selected;
        return [
          _config.labelOf(item),
          if (selected) _strings.selected,
          _strings.optionPosition(_index + 1, _items.length),
        ].join(', ');
    }
  }

  Widget _searchBox(BuildContext context) {
    final theme = _theme;
    final c = theme.colors;
    final style = DefaultTextStyle.of(context).style
        .merge(theme.body)
        .copyWith(color: c.foreground, decoration: TextDecoration.none);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _search.requestFocus,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: theme.unit * 3),
        child: Row(
          children: [
            // Keep a single live node attached while virtualized rows change.
            // Moving between two existing buttons does not change their names.
            if (nativeWindows)
              _Symbol(_Shape.search, c.muted)
            else
              Semantics(
                container: true,
                liveRegion: true,
                label: _statusLabel,
                child: _Symbol(_Shape.search, c.muted),
              ),
            SizedBox(width: theme.unit * 2),
            Expanded(
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  if (_text.text.isEmpty)
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Text(
                          _strings.search,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(color: c.muted),
                        ),
                      ),
                    ),
                  Semantics(
                    key: nativeWindows ? ValueKey(_statusRevision) : null,
                    container: nativeWindows,
                    label: [
                      // Keep the control name even when the first request
                      // fails before the input field receives focus.
                      if (_skipped != null)
                        '${_strings.skippedUnavailable} $_skipped',
                      if (nativeWindows &&
                          (_phase == _Phase.loading ||
                              (_phase == _Phase.ready && _index >= 0)))
                        _statusLabel,
                      '${_strings.search} ${_config.label}',
                      if (_phase == _Phase.failed ||
                          (!nativeWindows && _phase == _Phase.loading) ||
                          (_phase == _Phase.ready && _index < 0))
                        _statusLabel,
                    ].join(', '),
                    enabled: true,
                    child: Focus(
                      key: nativeWindows ? _editorKey : null,
                      canRequestFocus: false,
                      includeSemantics: false,
                      onKeyEvent: _onKey,
                      child: EditableText(
                        controller: _text,
                        focusNode: _search,
                        groupId: this,
                        style: style,
                        cursorColor: c.accent,
                        backgroundCursorColor: c.muted,
                        selectionColor: c.accent.withValues(alpha: .23),
                        textInputAction: TextInputAction.search,
                        autocorrect: false,
                        onEditingComplete: () {},
                        onSubmitted: (_) => _submit(),
                        onTapOutside: (_) {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, int i) {
    final theme = _theme;
    final c = theme.colors;
    final item = _items[i];
    final active = _index == i;
    final chosen = _selected == _config.idOf(item);
    final enabled = _enabled(item);
    final label = _config.labelOf(item);
    final state = WbOptionState(
      selected: chosen,
      enabled: enabled,
      highlighted: active,
    );
    final textColor = !enabled ? c.muted : (chosen ? c.accent : c.foreground);

    return Semantics(
      container: true,
      selected: chosen,
      enabled: enabled,
      label: label,
      button: true,
      onTap: enabled ? () => _pick(item) : null,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onHover: enabled ? (_) => _highlight(i) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _pick(item) : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: active ? c.highlight : null,
              borderRadius: BorderRadius.circular(theme.radius),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: theme.unit * 2),
              child: Row(
                children: [
                  Expanded(
                    child: _content(
                      style: theme.body.copyWith(color: textColor),
                      label: label,
                      child: _config.optionBuilder?.call(context, item, state),
                    ),
                  ),
                  SizedBox(width: theme.unit),
                  if (chosen)
                    _Symbol(_Shape.check, c.accent)
                  else if (!enabled)
                    _Symbol(_Shape.blocked, c.muted)
                  else
                    const SizedBox(width: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _message() {
    final c = _theme.colors;
    final failed = _phase == _Phase.failed;
    final text = switch (_phase) {
      _Phase.composing => _strings.search,
      _Phase.loading => _strings.loading,
      _Phase.failed => '${_strings.error} · ${_strings.retry}',
      _Phase.ready => _strings.empty,
    };
    return Semantics(
      button: failed,
      child: MouseRegion(
        cursor: failed ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: failed ? _submit : null,
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _theme.body.copyWith(color: failed ? c.error : c.muted),
            ),
          ),
        ),
      ),
    );
  }
}

// Vector marks keep the control usable in a plain WidgetsApp without icon fonts.
enum _Shape { down, up, search, clear, check, blocked }

class _Symbol extends StatelessWidget {
  const _Symbol(this.shape, this.color);
  final _Shape shape;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(16),
    painter: _SymbolPainter(shape, color),
  );
}

class _SymbolPainter extends CustomPainter {
  const _SymbolPainter(this.shape, this.color);
  final _Shape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    void line(double a, double b, double x, double y) =>
        canvas.drawLine(Offset(a, b), Offset(x, y), paint);
    switch (shape) {
      case _Shape.search:
        canvas.drawCircle(const Offset(7, 7), 4.75, paint);
        line(10.5, 10.5, 14, 14);
      case _Shape.clear:
        line(4.5, 4.5, 11.5, 11.5);
        line(11.5, 4.5, 4.5, 11.5);
      case _Shape.check:
        canvas.drawPath(
          Path()
            ..moveTo(2, 8)
            ..lineTo(6, 12)
            ..lineTo(14, 4),
          paint,
        );
      case _Shape.blocked:
        canvas.drawCircle(const Offset(8, 8), 6, paint);
        line(4, 4, 12, 12);
      case _Shape.up:
      case _Shape.down:
        final s = shape == _Shape.up ? -1.0 : 1.0;
        canvas.drawPath(
          Path()
            ..moveTo(3.5, 8 - 2 * s)
            ..lineTo(8, 8 + 2 * s)
            ..lineTo(12.5, 8 - 2 * s),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter oldDelegate) =>
      shape != oldDelegate.shape || color != oldDelegate.color;
}
