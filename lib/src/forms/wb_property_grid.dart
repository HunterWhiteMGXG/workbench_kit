import 'package:flutter/widgets.dart';

import '../interaction/kit_ui.dart';
import '../l10n/wb_strings.dart';
import '../theme/wb_theme.dart';
import 'wb_form.dart';

/// A property editor for one field. Supply a different editor for each type.
class WbProperty<T> {
  const WbProperty({
    required this.field,
    required this.label,
    required this.group,
    required this.editor,
    this.mixed = false,
  });
  final WbField<T> field;
  final String group, label;
  final bool mixed;
  final Widget Function(BuildContext context, T value, ValueChanged<T> set)
  editor;
  Widget _build(BuildContext context, WbFormController form) =>
      editor(context, form.read(field), (value) => form.set(field, value));
}

/// Grouped property editing with per-field reset and shared form errors.
class WbPropertyGrid extends StatefulWidget {
  const WbPropertyGrid({
    super.key,
    required this.controller,
    required this.properties,
    this.query = '',
    this.changedOnly = false,
    this.strings,
  });
  final WbFormController controller;
  final List<WbProperty<Object?>> properties;

  /// Case-insensitive filter over field IDs, labels and groups.
  final String query;
  final bool changedOnly;
  final WbStrings? strings;
  @override
  State<WbPropertyGrid> createState() => _PropertiesState();
}

class _PropertiesState extends State<WbPropertyGrid> {
  final _folded = <String>{};
  @override
  void didUpdateWidget(WbPropertyGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _folded.clear();
  }

  @override
  Widget build(BuildContext context) {
    final t = WbTheme.of(context),
        c = t.colors,
        s = widget.strings ?? WbStrings.of(context);
    final query = widget.query.trim().toLowerCase();
    return WbForm(
      controller: widget.controller,
      builder: (context, form) {
        final groups = <String, List<WbProperty<Object?>>>{};
        for (final p in widget.properties) {
          if (widget.changedOnly && !form.isDirty(p.field)) continue;
          if (query.isNotEmpty &&
              ![
                p.field.id,
                p.label,
                p.group,
              ].any((s) => s.toLowerCase().contains(query))) {
            continue;
          }
          (groups[p.group] ??= []).add(p);
        }
        if (groups.isEmpty) {
          return Center(
            child: Text(s.empty, style: t.body.copyWith(color: c.muted)),
          );
        }
        bool expanded(String group) =>
            query.isNotEmpty || !_folded.contains(group);
        Widget header(String group, List<WbProperty<Object?>> properties) {
          final error = properties
              .map((p) => form.error(p.field))
              .nonNulls
              .firstOrNull;
          final open = expanded(group);
          final label = !open && error != null ? '$group · $error' : group;
          return ColoredBox(
            color: c.canvas,
            child: KitButton(
              label,
              query.isNotEmpty
                  ? null
                  : () => setState(() {
                      if (!_folded.add(group)) _folded.remove(group);
                    }),
              expanded: open,
              child: Text(
                '${open ? "−" : "+"}  $label',
                style: t.body.copyWith(
                  color: error == null ? c.foreground : c.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }

        Widget line(WbProperty<Object?> p) {
          final dirty = form.isDirty(p.field), error = form.error(p.field);
          final label = Text(
            p.label,
            style: t.body.copyWith(color: c.foreground),
          );
          final edit = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.mixed && !dirty)
                Text(s.mixed, style: t.caption.copyWith(color: c.muted)),
              AbsorbPointer(
                absorbing: form.submitting,
                child: ExcludeFocus(
                  excluding: form.submitting,
                  child: p._build(context, form),
                ),
              ),
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(error, style: t.caption.copyWith(color: c.error)),
                ),
            ],
          );
          final reset = KitButton(
            '${s.restore} ${p.label}',
            dirty && !form.submitting ? () => form.reset(p.field) : null,
            compact: true,
            child: Text(
              s.restore,
              style: t.caption.copyWith(color: dirty ? c.accent : c.muted),
            ),
          );
          return Container(
            key: ValueKey((form, p.field)),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                if (box.maxWidth < 320 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: label),
                          reset,
                        ],
                      ),
                      edit,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 2, child: label),
                    Expanded(flex: 4, child: edit),
                    reset,
                  ],
                );
              },
            ),
          );
        }

        return ListView(
          primary: false,
          padding: EdgeInsets.zero,
          children: [
            for (final group in groups.entries) ...[
              header(group.key, group.value),
              if (expanded(group.key))
                for (final p in group.value) line(p),
            ],
          ],
        );
      },
    );
  }
}
