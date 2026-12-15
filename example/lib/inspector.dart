import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'catalog.dart';
import 'gallery.dart';
import 'lab_icons.dart';

Future<void> copyText(
  BuildContext context,
  String value,
  String message,
) async {
  try {
    await Clipboard.setData(ClipboardData(text: value));
  } on PlatformException {
    if (!context.mounted) return;
    message = context.t(
      '无法写入剪贴板，请手动复制。',
      'Clipboard unavailable. Select the text to copy it.',
    );
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
}

class Inspector extends StatelessWidget {
  const Inspector({
    super.key,
    required this.item,
    required this.flag,
    required this.density,
    required this.onFlag,
    required this.onDensity,
    required this.onReset,
  });
  final Component item;
  final bool flag;
  final WbDensity density;
  final ValueChanged<bool> onFlag;
  final ValueChanged<WbDensity> onDensity;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final c = context.c;
      final tight = box.maxHeight < 650 || box.maxWidth < 354;
      final large = MediaQuery.textScalerOf(context).scale(16) > 20;
      final small = large || box.maxWidth < 310;
      final gap = tight ? 12.0 : 18.0;
      final code = item.snippet(context, flag, density);
      final buttonStyle = TextStyle(
        fontSize: tight ? 15 : 17,
        color: c.foreground,
      );
      Widget field(String label, Widget control) {
        final text = Text(label, style: buttonStyle);
        return small
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [text, const SizedBox(height: 6), control],
              )
            : Row(
                children: [
                  Expanded(child: text),
                  control,
                ],
              );
      }

      final tabs = Row(
        children: [
          for (final v in WbDensity.values)
            Expanded(
              child: Semantics(
                selected: v == density,
                button: true,
                child: Material(
                  color: v == density ? c.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(5),
                  child: InkWell(
                    onTap: () => onDensity(v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        v == WbDensity.compact
                            ? context.t('紧凑', 'Compact')
                            : context.t('舒适', 'Comfy'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: tight ? 14 : 15,
                          fontWeight: FontWeight.w500,
                          color: v == density
                              ? (context.dark ? c.canvas : Colors.white)
                              : c.foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.line),
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: BoxConstraints(minHeight: tight ? 48 : 60),
                padding: EdgeInsets.only(left: gap, right: 6),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: context.line)),
                ),
                child: Row(
                  children: [
                    Icon(
                      LabIcons.adjustmentsHorizontal,
                      size: 22,
                      color: c.foreground,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.t('属性', 'Properties'),
                        style: TextStyle(
                          fontSize: tight ? 17 : 19,
                          fontWeight: FontWeight.w600,
                          color: c.foreground,
                        ),
                      ),
                    ),
                    if (large)
                      IconButton(
                        onPressed: onReset,
                        icon: const Icon(LabIcons.refresh),
                        tooltip: context.t('重置', 'Reset'),
                      )
                    else
                      TextButton.icon(
                        onPressed: onReset,
                        icon: const Icon(LabIcons.refresh, size: 18),
                        style: TextButton.styleFrom(foregroundColor: c.muted),
                        label: Text(
                          context.t('重置', 'Reset'),
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(gap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MergeSemantics(
                      child: field(
                        item.toggle.inLocale(context),
                        Switch(
                          key: const ValueKey('parameter'),
                          value: flag,
                          activeTrackColor: c.accent,
                          inactiveTrackColor: c.border,
                          thumbColor: WidgetStatePropertyAll(
                            context.dark ? c.foreground : Colors.white,
                          ),
                          trackOutlineColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: onFlag,
                        ),
                      ),
                    ),
                    if (item.hasDensity) ...[
                      SizedBox(height: gap),
                      field(
                        context.t('密度', 'Density'),
                        Container(
                          width: small
                              ? null
                              : math.min(box.maxWidth * .58, 230),
                          decoration: BoxDecoration(
                            color: c.canvas,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: c.border),
                          ),
                          child: tabs,
                        ),
                      ),
                    ],
                    Divider(height: gap * 2.5, color: c.border),
                    Row(
                      children: [
                        FlutterLogo(size: tight ? 22 : 26),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'example.dart',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: c.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: gap),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.hasBoundedHeight
                            ? math.max(
                                132,
                                box.maxHeight - (item.hasDensity ? 340 : 292),
                              )
                            : 400,
                      ),
                      child: _CodeBlock(code: code, small: tight),
                    ),
                    SizedBox(height: gap * 1.25),
                    FilledButton.icon(
                      key: const ValueKey('copy-code'),
                      onPressed: () => copyText(
                        context,
                        code,
                        context.t('代码已复制', 'Code copied'),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: context.dark ? c.canvas : Colors.white,
                        minimumSize: Size(0, tight ? 42 : 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(LabIcons.copy, size: 21),
                      label: Text(
                        context.t('复制代码', 'Copy code'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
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
    },
  );
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, required this.small});
  final String code;
  final bool small;

  static final _tokens = RegExp(
    r"'[^'\n]*'|\b(true|false|null|const|[A-Z]\w*)\b",
  );
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final style = TextStyle(
      fontFamily: 'RobotoMono',
      fontFamilyFallback: const ['WorkbenchSC'],
      fontSize: small ? 14 : 18,
      height: 1.65,
      color: c.foreground,
    );
    final parts = <InlineSpan>[];
    code.splitMapJoin(
      _tokens,
      onNonMatch: (s) {
        parts.add(TextSpan(text: s));
        return s;
      },
      onMatch: (m) {
        final word = m[0]!;
        final color = word.startsWith("'")
            ? (context.dark ? const Color(0xffffcf91) : const Color(0xff935200))
            : word[0].toLowerCase() == word[0]
            ? (context.dark ? const Color(0xffe7a4ff) : const Color(0xff8528a8))
            : (context.dark
                  ? const Color(0xff7fc4ff)
                  : const Color(0xff245bd6));
        parts.add(
          TextSpan(
            text: word,
            style: TextStyle(color: color),
          ),
        );
        return word;
      },
    );
    final count = code.split('\n').length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.dark ? c.surface : c.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.border),
      ),
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SingleChildScrollView(
          primary: false,
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14),
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: context.line)),
                  ),
                  child: Text(
                    List.generate(count, (i) => '${i + 1}').join('\n'),
                    textAlign: TextAlign.right,
                    style: style.copyWith(color: c.muted),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14),
                child: SelectionArea(
                  child: Text.rich(TextSpan(style: style, children: parts)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ApiReference extends StatelessWidget {
  const ApiReference({super.key, required this.item});
  final Component item;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 26),
    child: SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.api,
            style: TextStyle(
              color: context.c.foreground,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "import 'package:workbench_kit/workbench_kit.dart';",
            style: TextStyle(color: context.c.muted, fontFamily: 'RobotoMono'),
          ),
          for (final parameter in item.parameters) ...[
            Divider(height: 32, color: context.line),
            Text(
              parameter.$1,
              style: TextStyle(
                color: context.c.accent,
                fontFamily: 'RobotoMono',
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.t(parameter.$2, parameter.$3),
              style: TextStyle(
                color: context.c.foreground,
                fontSize: 16,
                height: 1.55,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
