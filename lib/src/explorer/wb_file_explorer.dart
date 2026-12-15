import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../commands/wb_commands.dart';
import '../interaction/kit_ui.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';
import '../tree/wb_tree.dart';

/// A controlled tree with file actions. The host owns the model and commits
/// changes only after success. Throw from an action to keep the dialog open.
class WbFileExplorer<T extends Object, K extends Object>
    extends StatefulWidget {
  const WbFileExplorer({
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
    required this.lookup,
    this.onRename,
    this.validateName,
    this.onDelete,
    this.canModify,
    this.errorLabel,
    this.nodeBuilder,
    this.more = const [],
    this.focusNode,
    this.strings,
    this.onLoadError,
  });
  final String label;
  final List<T> roots;
  final K Function(T) idOf;
  final String Function(T) labelOf;
  final bool Function(T) hasChildren;
  final FutureOr<List<T>> Function(T) loadChildren;
  final K? selectedId;
  final Set<K> expandedIds;
  final ValueChanged<K> onSelected;
  final ValueChanged<Set<K>> onExpandedChanged;
  final T? Function(K) lookup;
  final FutureOr<void> Function(T, String)? onRename;

  /// Validates the trimmed name against the current item before saving.
  /// Returning a message keeps the dialog open and skips the host write.
  final String? Function(T, String)? validateName;
  final FutureOr<void> Function(T)? onDelete;
  final bool Function(T)? canModify;
  final String Function(Object error)? errorLabel;
  final Widget Function(BuildContext, T, WbTreeNodeState)? nodeBuilder;
  final List<WbMenuItem> more;
  final FocusNode? focusNode;
  final WbStrings? strings;
  final void Function(K? id, Object error, StackTrace stack)? onLoadError;
  @override
  State<WbFileExplorer<T, K>> createState() => _ExplorerState<T, K>();
}

class _ExplorerState<T extends Object, K extends Object>
    extends State<WbFileExplorer<T, K>> {
  final _focus = FocusNode(debugLabel: 'Files');
  final _dialogs = KitDialogs();
  FocusNode get _entry => widget.focusNode ?? _focus;
  K? _cursor;
  int _revision = 0;
  T? get _item {
    final id = _cursor ?? widget.selectedId;
    return id == null ? widget.roots.firstOrNull : widget.lookup(id);
  }

  WbStrings get strings => widget.strings ?? WbStrings.of(context);
  String? _reason(bool rename) {
    final item = _item;
    if (item == null) return strings.noSelection;
    if (!(widget.canModify?.call(item) ?? true) ||
        (rename ? widget.onRename == null : widget.onDelete == null)) {
      return strings.readOnly;
    }
    return null;
  }

  Future<void> _change(bool rename) async {
    final item = _item;
    if (item == null || _reason(rename) != null) return;
    final id = widget.idOf(item);
    final s = strings;
    final title = rename ? s.rename : s.remove;
    final changed = await _dialogs.show<bool>(
      context,
      label: title,
      dismissible: false,
      child: _FileDialog(
        title: title,
        strings: s,
        name: widget.labelOf(item),
        rename: rename,
        errorLabel: widget.errorLabel,
        apply: (name) async {
          if (!mounted) throw StateError('Explorer disposed');
          final target = widget.lookup(id);
          if (target == null || widget.idOf(target) != id) return s.noSelection;
          if (!(widget.canModify?.call(target) ?? true) ||
              (rename ? widget.onRename == null : widget.onDelete == null)) {
            return s.readOnly;
          }
          if (rename) {
            final error = widget.validateName?.call(target, name);
            if (error != null) return error;
            await widget.onRename!(target, name);
          } else {
            await widget.onDelete!(target);
          }
          return null;
        },
      ),
    );
    if (!mounted) return;
    if (changed == true) {
      setState(() {
        _revision++;
        _cursor = rename ? id : null;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) != false) {
        _entry.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _dialogs.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return WbCommandScope(
      strings: s,
      commands: [
        WbCommand(
          id: 'file.rename',
          label: s.rename,
          group: widget.label,
          shortcut: const SingleActivator(LogicalKeyboardKey.f2),
          shortcutLabel: 'F2',
          disabledReason: () => _reason(true),
          run: () => _change(true),
        ),
        WbCommand(
          id: 'file.delete',
          label: s.remove,
          group: widget.label,
          shortcut: const SingleActivator(LogicalKeyboardKey.delete),
          shortcutLabel: 'Del',
          disabledReason: () => _reason(false),
          run: () => _change(false),
        ),
      ],
      child: Builder(
        builder: (scope) => WbTree<T, K>(
          key: ValueKey(_revision),
          label: widget.label,
          roots: widget.roots,
          idOf: widget.idOf,
          labelOf: widget.labelOf,
          hasChildren: widget.hasChildren,
          loadChildren: widget.loadChildren,
          selectedId: widget.selectedId,
          expandedIds: widget.expandedIds,
          onSelected: widget.onSelected,
          onExpandedChanged: widget.onExpandedChanged,
          onLoadError: widget.onLoadError,
          nodeBuilder: widget.nodeBuilder,
          focusNode: _entry,
          strings: s,
          onActiveChanged: (item) => _cursor = widget.idOf(item),
          onContextMenu: (item, position) {
            _cursor = widget.idOf(item);
            if (!widget.hasChildren(item) && widget.selectedId != _cursor) {
              widget.onSelected(_cursor!);
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!scope.mounted) return;
              WbContextMenu.show(
                scope,
                position: position,
                items: [
                  const WbMenuItem.command('file.rename'),
                  const WbMenuItem.command('file.delete'),
                  ...widget.more,
                ],
              );
            });
            WidgetsBinding.instance.scheduleFrame();
          },
        ),
      ),
    );
  }
}

class _FileDialog extends StatefulWidget {
  const _FileDialog({
    required this.title,
    required this.name,
    required this.rename,
    required this.strings,
    required this.apply,
    required this.errorLabel,
  });
  final String title, name;
  final bool rename;
  final WbStrings strings;
  final Future<String?> Function(String) apply;
  final String Function(Object)? errorLabel;
  @override
  State<_FileDialog> createState() => _DialogState();
}

class _DialogState extends State<_FileDialog> {
  late String name = widget.name;
  bool busy = false;
  String? error;
  void close() {
    if (!busy) Navigator.pop(context, false);
  }

  Future<void> save() async {
    if (busy) return;
    if (widget.rename && name.trim().isEmpty) {
      setState(() => error = widget.strings.requiredName);
      return;
    }
    if (widget.rename && name.trim() == widget.name) {
      close();
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final message = await widget.apply(name.trim());
      if (!mounted) return;
      if (message == null) {
        final route = ModalRoute.of<bool>(context);
        if (route?.isCurrent == true) {
          Navigator.pop(context, true);
        } else if (route != null && route.isActive) {
          Navigator.of(context).removeRoute(route, true);
        }
      } else {
        setState(() {
          busy = false;
          error = message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = widget.errorLabel?.call(e) ?? widget.strings.failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context), s = widget.strings;
    return PopScope(
      canPop: !busy,
      child: Focus(
        autofocus: !widget.rename,
        onKeyEvent: (_, e) {
          if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
            close();
            return KeyEventResult.handled;
          }
          if (e is KeyDownEvent && !widget.rename && isConfirm(e.logicalKey)) {
            save();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: t.title),
              const SizedBox(height: 14),
              if (widget.rename)
                KitInput(
                  label: widget.title,
                  value: name,
                  autofocus: true,
                  selectAll: true,
                  enabled: !busy,
                  onChanged: (v) => setState(() {
                    name = v;
                    error = null;
                  }),
                  onSubmitted: save,
                )
              else
                Text(widget.name),
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: t.body.copyWith(color: t.colors.error),
                  ),
                ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  KitButton(s.cancel, busy ? null : close),
                  KitButton(
                    busy
                        ? s.loading
                        : error == null
                        ? s.confirm
                        : s.retry,
                    busy ? null : save,
                    primary: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
