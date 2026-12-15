import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../interaction/kit_ui.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';

/// One local action. A non-null [disabledReason] result prevents execution.
@immutable
class WbCommand {
  const WbCommand({
    required this.id,
    required this.label,
    required this.run,
    this.group = '',
    this.keywords = const [],
    this.shortcut,
    this.shortcutLabel,
    this.visible,
    this.disabledReason,
  });
  final String id, label, group;
  final List<String> keywords;
  final SingleActivator? shortcut;
  final String? shortcutLabel;
  final bool Function()? visible;
  final String? Function()? disabledReason;
  final FutureOr<void> Function() run;
}

/// Local commands shadow matching IDs in ancestor scopes. No global listener.
class WbCommandScope extends StatefulWidget {
  const WbCommandScope({
    super.key,
    required this.commands,
    required this.child,
    this.onError,
    this.paletteShortcut = const SingleActivator(
      LogicalKeyboardKey.keyK,
      control: true,
    ),
    this.strings,
  });
  final List<WbCommand> commands;
  final Widget child;
  final SingleActivator? paletteShortcut;
  final WbStrings? strings;
  final void Function(String id, Object error, StackTrace stack)? onError;

  static WbCommandScopeState of(BuildContext context) =>
      context.findAncestorStateOfType<WbCommandScopeState>() ??
      (throw FlutterError('Add a WbCommandScope above this control.'));
  @override
  WbCommandScopeState createState() => WbCommandScopeState();
}

/// Resolves commands at execution time, including shortcuts and recent entries.
class WbCommandScopeState extends State<WbCommandScope> {
  final _recent = <String>[];
  final _dialogs = KitDialogs();
  final _changes = ValueNotifier(0);

  @override
  void didUpdateWidget(WbCommandScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The open menu lives in a separate route outside the rebuilt subtree.
    scheduleMicrotask(() {
      if (mounted) _changes.value++;
    });
  }

  @override
  void dispose() {
    _dialogs.dispose();
    _changes.dispose();
    super.dispose();
  }

  final _busy = <String>{};
  WbCommandScopeState? get _parent =>
      context.findAncestorStateOfType<WbCommandScopeState>();
  WbStrings get strings => widget.strings ?? WbStrings.of(context);
  List<String> get recent => List.unmodifiable(_recent);

  Map<String, WbCommand> get commands {
    final result = <String, WbCommand>{};
    for (
      WbCommandScopeState? scope = this;
      scope != null;
      scope = scope._parent
    ) {
      for (final command in scope.widget.commands) {
        result.putIfAbsent(command.id, () => command);
      }
    }
    result.removeWhere((_, c) => !(c.visible?.call() ?? true));
    return Map.unmodifiable(result);
  }

  WbCommandScopeState? _owner(String id) {
    for (
      WbCommandScopeState? scope = this;
      scope != null;
      scope = scope._parent
    ) {
      if (scope.widget.commands.any((c) => c.id == id)) return scope;
    }
    return null;
  }

  String? reason(WbCommand command) =>
      _owner(command.id)?._busy.contains(command.id) == true
      ? strings.loading
      : command.disabledReason?.call();

  Future<bool> execute(String id) async {
    if (!mounted) return false;
    final command = commands[id];
    if (command == null || reason(command) != null) return false;
    final owner = _owner(id)!;
    owner._busy.add(id);
    owner._changes.value++;
    try {
      await command.run();
      if (mounted) {
        _recent.remove(id);
        _recent.insert(0, id);
        if (_recent.length > 6) _recent.removeLast();
      }
      return true;
    } catch (error, stack) {
      if (owner.mounted && owner.widget.onError != null) {
        owner.widget.onError!(id, error, stack);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'workbench_kit',
            context: ErrorDescription('running command $id'),
          ),
        );
      }
      return false;
    } finally {
      owner._busy.remove(id);
      if (owner.mounted) owner._changes.value++;
    }
  }

  KeyEventResult _handle(FocusNode node, KeyEvent event) {
    final source = FocusManager.instance.primaryFocus?.context;
    if (event is KeyUpEvent ||
        source == null ||
        source.findAncestorStateOfType<EditableTextState>() != null ||
        source.findAncestorStateOfType<WbCommandScopeState>() != this) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (widget.paletteShortcut?.accepts(event, keyboard) == true) {
      if (event is KeyDownEvent) WbCommandPalette.show(source);
      return KeyEventResult.handled;
    }
    for (final command in commands.values) {
      if (command.shortcut?.accepts(event, keyboard) == true) {
        if (event is KeyDownEvent) unawaited(execute(command.id));
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.commands.map((c) => c.id).toSet().length == widget.commands.length,
      'Command IDs must be unique inside a scope.',
    );
    return Focus(
      canRequestFocus: false,
      includeSemantics: false,
      onKeyEvent: _handle,
      child: widget.child,
    );
  }
}

/// A command reference, or a named submenu of other references.
@immutable
class WbMenuItem {
  const WbMenuItem.command(this.id) : label = '', children = const [];
  const WbMenuItem.submenu(this.label, this.children) : id = null;
  final String? id;
  final String label;
  final List<WbMenuItem> children;
}

/// Right click, long press, the menu key or Shift+F10 on a focused descendant.
class WbContextMenu extends StatelessWidget {
  const WbContextMenu({super.key, required this.child, required this.items});
  final Widget child;
  final List<WbMenuItem> items;

  static Future<bool> show(
    BuildContext context, {
    required Offset position,
    required List<WbMenuItem> items,
  }) => _present(context, items, position);

  @override
  Widget build(BuildContext context) {
    void open(Offset position) =>
        show(context, position: position, items: items);
    return Focus(
      canRequestFocus: false,
      includeSemantics: false,
      onKeyEvent: (_, e) {
        if (e.logicalKey != LogicalKeyboardKey.contextMenu &&
            !(e.logicalKey == LogicalKeyboardKey.f10 &&
                HardwareKeyboard.instance.isShiftPressed)) {
          return KeyEventResult.ignored;
        }
        if (e is KeyDownEvent) {
          final box = context.findRenderObject()! as RenderBox;
          open(box.localToGlobal(box.size.center(Offset.zero)));
        }
        return KeyEventResult.handled;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp: (d) => open(d.globalPosition),
        onLongPressStart: (d) => open(d.globalPosition),
        child: child,
      ),
    );
  }
}

/// Opens a searchable, keyboard-navigable view of the nearest command scope.
class WbCommandPalette extends StatelessWidget {
  const WbCommandPalette({super.key, this.label});
  final String? label;
  static Future<bool> show(BuildContext context) =>
      _present(context, null, null);
  @override
  Widget build(BuildContext context) => KitButton(
    label ?? WbCommandScope.of(context).strings.commands,
    () => show(context),
  );
}

Future<bool> _present(
  BuildContext context,
  List<WbMenuItem>? items,
  Offset? anchor,
) async {
  final scope = WbCommandScope.of(context);
  final strings = scope.strings;
  final previous = FocusManager.instance.primaryFocus;
  final id = await scope._dialogs.show<String>(
    context,
    label: items == null ? strings.commands : strings.menu,
    width: items == null ? 540 : 282,
    position: anchor,
    child: _CommandList(scope, items, strings),
  );
  if (!scope.mounted || !context.mounted) return false;
  if (previous?.context != null && previous!.canRequestFocus) {
    previous.requestFocus();
  }
  if (id == null) return false;
  return scope.execute(id);
}

typedef _Entry = ({
  WbMenuItem item,
  String label,
  String group,
  String? reason,
  String? shortcut,
});

class _CommandList extends StatefulWidget {
  const _CommandList(this.scope, this.items, this.strings);
  final WbCommandScopeState scope;
  final List<WbMenuItem>? items;
  final WbStrings strings;
  @override
  State<_CommandList> createState() => _CommandListState();
}

class _CommandListState extends State<_CommandList> {
  final _path = <({WbMenuItem menu, int index, double offset})>[];
  final _scroll = ScrollController();
  String _query = '';
  int _current = 0;
  bool _closing = false;
  bool get _palette => widget.items == null;
  final _scopes = <WbCommandScopeState>[];
  List<_Entry> _visible = const [];

  @override
  void initState() {
    super.initState();
    for (
      WbCommandScopeState? scope = widget.scope;
      scope != null && scope.mounted;
      scope = scope._parent
    ) {
      _scopes.add(scope);
      scope._changes.addListener(_refresh);
    }
  }

  void _refresh() {
    if (_closing || !widget.scope.mounted) return;
    final id = _current < _visible.length ? _visible[_current].item.id : null;
    setState(() {
      if (id != null) {
        final index = _entries().indexWhere((entry) => entry.item.id == id);
        _current = math.max(0, index);
      }
    });
  }

  @override
  void dispose() {
    for (final scope in _scopes) {
      scope._changes.removeListener(_refresh);
    }
    _scroll.dispose();
    super.dispose();
  }

  List<_Entry> _entries() {
    if (!widget.scope.mounted) return [];
    final commands = widget.scope.commands;
    final recent = widget.scope.recent;
    final list = <_Entry>[];
    bool available(WbMenuItem item) => item.id == null
        ? item.children.any(available)
        : commands.containsKey(item.id);
    final items = _palette
        ? commands.keys.map(WbMenuItem.command)
        : _path.isEmpty
        ? widget.items!
        : _path.last.menu.children;
    final words = _query.trim().toLowerCase().split(RegExp(r'\s+'));
    for (final item in items.where(available)) {
      final c = commands[item.id];
      if (c == null) {
        list.add((
          item: item,
          label: item.label,
          group: '',
          reason: null,
          shortcut: '›',
        ));
        continue;
      }
      final haystack = [
        c.label,
        c.group,
        c.id,
        ...c.keywords,
      ].join(' ').toLowerCase();
      if (!words.every(haystack.contains)) continue;
      list.add((
        item: item,
        label: c.label,
        group: _palette && _query.isEmpty && recent.contains(c.id)
            ? widget.strings.recent
            : _palette
            ? c.group
            : '',
        reason: widget.scope.reason(c),
        shortcut: c.shortcutLabel,
      ));
    }
    if (_palette) {
      final groups = {widget.strings.recent, ...list.map((e) => e.group)};
      final sorted = <_Entry>[];
      for (final group in groups) {
        final entries = list.where((e) => e.group == group).toList();
        if (group == widget.strings.recent) {
          entries.sort(
            (a, b) => recent
                .indexOf(a.item.id!)
                .compareTo(recent.indexOf(b.item.id!)),
          );
        }
        sorted.addAll(entries);
      }
      return sorted;
    }
    return list;
  }

  void _reset(VoidCallback change) {
    setState(() {
      change();
      _current = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    if (_path.isNotEmpty) {
      final parent = _path.removeLast();
      setState(() => _current = parent.index);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        _scroll.jumpTo(
          parent.offset.clamp(0.0, _scroll.position.maxScrollExtent),
        );
      });
    } else if (!_closing) {
      _closing = true;
      Navigator.pop(context);
    }
  }

  void _activate(_Entry entry) {
    if (_closing || entry.reason != null) return;
    if (entry.item.id == null) {
      _reset(
        () => _path.add((
          menu: entry.item,
          index: _current,
          offset: _scroll.hasClients ? _scroll.offset : 0.0,
        )),
      );
    } else {
      _closing = true;
      Navigator.pop(context, entry.item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context);
    final c = t.colors;
    final s = widget.strings;
    final entries = _visible = _entries();
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final height = math.max(t.density.height, 34 * scale);
    if (_current >= entries.length ||
        (entries.isNotEmpty && entries[_current].reason != null)) {
      _current = math.max(0, entries.indexWhere((e) => e.reason == null));
    }
    void choose() {
      if (entries.isNotEmpty) _activate(entries[_current]);
    }

    KeyEventResult key(KeyEvent e) {
      final k = e.logicalKey;
      if (e is KeyUpEvent) return KeyEventResult.ignored;
      if (k == LogicalKeyboardKey.escape ||
          (!_palette && k == LogicalKeyboardKey.arrowLeft)) {
        if (e is KeyDownEvent) _back();
      } else if (isConfirm(k) ||
          (!_palette &&
              (k == LogicalKeyboardKey.space ||
                  k == LogicalKeyboardKey.arrowRight))) {
        if (e is KeyDownEvent &&
            (k != LogicalKeyboardKey.arrowRight ||
                (entries.isNotEmpty && entries[_current].item.id == null))) {
          choose();
        }
      } else if (k == LogicalKeyboardKey.arrowDown ||
          k == LogicalKeyboardKey.arrowUp ||
          k == LogicalKeyboardKey.pageDown ||
          k == LogicalKeyboardKey.pageUp ||
          (!_palette &&
              (k == LogicalKeyboardKey.home || k == LogicalKeyboardKey.end))) {
        if (entries.isEmpty) return KeyEventResult.handled;
        final forward =
            k == LogicalKeyboardKey.arrowDown ||
            k == LogicalKeyboardKey.pageDown ||
            k == LogicalKeyboardKey.end;
        final page =
            k == LogicalKeyboardKey.pageDown || k == LogicalKeyboardKey.pageUp;
        final step = page && _scroll.hasClients
            ? math.max(1, (_scroll.position.viewportDimension / height).floor())
            : 1;
        final delta = forward ? 1 : -1;
        final edge =
            k == LogicalKeyboardKey.home || k == LogicalKeyboardKey.end;
        final goal = edge
            ? (forward ? entries.length - 1 : 0)
            : (_current + delta * step).clamp(0, entries.length - 1);
        var next = _current;
        for (
          var i = _current + delta;
          i >= 0 && i < entries.length;
          i += delta
        ) {
          if (entries[i].reason != null) continue;
          next = i;
          if ((i - goal) * delta >= 0) break;
        }
        setState(() => _current = next);
        if (_scroll.hasClients) {
          final pos = _scroll.position;
          final top = next * height;
          final target = top < pos.pixels
              ? top
              : math.max(pos.pixels, top + height - pos.viewportDimension);
          _scroll.jumpTo(target.clamp(0.0, pos.maxScrollExtent));
        }
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }

    return Focus(
      includeSemantics: false,
      autofocus: !_palette,
      canRequestFocus: !_palette,
      onKeyEvent: (_, e) => _palette ? KeyEventResult.ignored : key(e),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_palette)
              Padding(
                padding: const EdgeInsets.all(6),
                child: KitInput(
                  label: s.commands,
                  hint: s.commands,
                  value: _query,
                  autofocus: true,
                  onChanged: (q) => _reset(() => _query = q),
                  onSubmitted: choose,
                  onKey: key,
                ),
              ),
            if (_path.isNotEmpty)
              KitButton('‹  ${_path.last.menu.label}', _back),
            Flexible(
              child: entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(s.empty),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      primary: false,
                      controller: _scroll,
                      padding: EdgeInsets.zero,
                      itemCount: entries.length,
                      itemExtent: height,
                      itemBuilder: (context, i) {
                        final entry = entries[i];
                        final enabled = entry.reason == null;
                        final active = _current == i && enabled;
                        final extra = entry.reason ?? entry.shortcut;
                        return Semantics(
                          container: true,
                          button: true,
                          enabled: enabled,
                          focusable: enabled,
                          liveRegion: active && _palette,
                          focused: active && !_palette,
                          child: MouseRegion(
                            cursor: enabled
                                ? SystemMouseCursors.click
                                : SystemMouseCursors.basic,
                            onHover: (_) {
                              if (enabled && i != _current) {
                                setState(() => _current = i);
                              }
                            },
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: enabled ? () => _activate(entry) : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(t.radius),
                                  color: active ? c.highlight : null,
                                ),
                                child: Row(
                                  children: [
                                    if (entry.group.isNotEmpty)
                                      SizedBox(
                                        width: math.min(
                                          110,
                                          MediaQuery.sizeOf(context).width *
                                              .22,
                                        ),
                                        child: Text(
                                          entry.group,
                                          style: t.caption.copyWith(
                                            color: c.muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        entry.label,
                                        style: t.body.copyWith(
                                          color: !enabled
                                              ? c.muted
                                              : active
                                              ? c.accent
                                              : c.foreground,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (extra != null)
                                      Expanded(
                                        child: Text(
                                          extra,
                                          textAlign: TextAlign.end,
                                          style: t.caption.copyWith(
                                            color: c.muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
