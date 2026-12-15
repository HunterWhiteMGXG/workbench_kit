import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';
import 'members.dart';
import 'preview_art.dart';

enum _Mode { normal, readOnly, disabled }

enum _Data { local, delayed, failure, empty }

class Playground extends StatefulWidget {
  const Playground({super.key});
  @override
  State<Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<Playground> {
  final _owners = <Member?>[members.first, members[1]];
  int _file = 0;
  bool _showCode = false;
  bool _clear = true;
  bool _avatars = true;
  bool _failed = false;
  _Data _data = _Data.local;
  _Mode _mode = _Mode.normal;
  WbDensity _density = WbDensity.comfortable;

  void _reset() => setState(() {
    _owners[0] = members[0];
    _owners[1] = members[1];
    _file = 0;
    _mode = _Mode.normal;
    _data = _Data.local;
    _density = WbDensity.comfortable;
    _failed = false;
    _clear = true;
    _avatars = true;
  });

  FutureOr<List<Member>> _search(String q) {
    final matches = members.where((member) => member.matches(q)).toList();
    switch (_data) {
      case _Data.local:
        return matches;
      case _Data.empty:
        return const [];
      case _Data.failure:
        if (!_failed) {
          _failed = true;
          throw StateError('Sample failure');
        }
        return matches;
      case _Data.delayed:
        final delay = q == '张伟' ? 80 : 600;
        return Future.delayed(Duration(milliseconds: delay), () => matches);
    }
  }

  String get _snippet =>
      """WbSelect<Member, String>(
  label: '${context.t('负责人', 'Owner')}',
  value: owner,
  idOf: (person) => person.id,
  labelOf: (person) => person.label(context),
  loadOptions: search,
  isOptionEnabled: (person) => person.active,
  density: WbDensity.${_density.name},
  enabled: ${_mode != _Mode.disabled},
  readOnly: ${_mode == _Mode.readOnly},
  allowClear: $_clear,
${_avatars ? '''  valueBuilder: (_, person) => MemberRow(person),
  optionBuilder: (_, person, state) => MemberRow(person),
''' : ''}  onChanged: (person) => setState(() => owner = person),
)""";

  Widget _tab(bool code, IconData icon, String text) {
    final active = _showCode == code;
    return Semantics(
      selected: active,
      child: InkWell(
        onTap: () => setState(() => _showCode = code),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: active ? context.c.accent : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 17,
                color: active ? context.c.accent : context.c.muted,
              ),
              const SizedBox(width: 7),
              Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: active ? context.c.accent : context.c.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sample(BuildContext context) {
    final c = context.c;
    if (_showCode) {
      return ColoredBox(
        color: c.canvas,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            primary: false,
            child: SelectionArea(
              child: Text(
                _snippet,
                style: TextStyle(
                  color: c.foreground,
                  fontFamily: 'monospace',
                  fontFamilyFallback: const ['WorkbenchSC'],
                  fontSize: 13,
                  height: 1.65,
                ),
              ),
            ),
          ),
        ),
      );
    }
    final file = _file;
    final owner = _owners[file];
    return ColoredBox(
      color: c.canvas,
      child: CustomPaint(
        painter: DotGrid(
          context.dark ? c.border : c.border.withValues(alpha: .84),
        ),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 500 ? 12 : 28,
            vertical: 36,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 364),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x160D2446),
                  offset: Offset(0, 6),
                  blurRadius: 24,
                ),
                BoxShadow(
                  color: Color(0x0F122440),
                  offset: Offset(0, 2),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 92,
                  child: CustomPaint(painter: CoverArt(file == 1)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file == 0
                                  ? context.t('首页封面', 'Homepage cover')
                                  : context.t('启动图', 'Splash screen'),
                              style: TextStyle(
                                color: c.foreground,
                                fontWeight: FontWeight.w600,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.t(
                                '春季发布  /  设计稿',
                                'Spring launch  /  Designs',
                              ),
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _file = 1 - file;
                          _failed = false;
                        }),
                        tooltip: context.t('切换资源', 'Switch resource'),
                        icon: Icon(
                          Icons.swap_horiz_rounded,
                          size: 21,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 21, 22, 24),
                  child: WbSelect<Member, String>(
                    key: ValueKey((file, _data)),
                    label: context.t('负责人', 'Owner'),
                    value: owner,
                    idOf: (person) => person.id,
                    labelOf: (person) => person.label(context),
                    density: _density,
                    loadOptions: _search,
                    enabled: _mode != _Mode.disabled,
                    readOnly: _mode == _Mode.readOnly,
                    isOptionEnabled: (person) => person.active,
                    allowClear: _clear,
                    valueBuilder: _avatars
                        ? (_, person) => MemberRow(person)
                        : null,
                    optionBuilder: _avatars
                        ? (_, person, state) => MemberRow(person)
                        : null,
                    onChanged: (person) =>
                        setState(() => _owners[file] = person),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stage(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tab(
                false,
                Icons.visibility_outlined,
                context.t('预览', 'Preview'),
              ),
              const SizedBox(width: 4),
              _tab(true, Icons.code_rounded, context.t('代码', 'Code')),
              const Spacer(),
              if (_showCode)
                IconButton(
                  tooltip: context.t('复制代码', 'Copy snippet'),
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _snippet));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              context.t('代码已复制', 'Copied to clipboard'),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                    }
                  },
                ),
            ],
          ),
        ),
        Expanded(child: _sample(context)),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: context.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 13),
            child: Row(
              children: [
                Text(
                  context.t('当前值', 'Value'),
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _owners[_file]?.label(context) ??
                        context.t('未选择', 'No selection'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.foreground),
                  ),
                ),
                Text(
                  _owners[_file]?.id ?? 'null',
                  style: TextStyle(
                    color: c.muted,
                    fontSize: 12,
                    fontFamily: 'monospace',
                    fontFamilyFallback: const ['WorkbenchSC'],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _toggle(String text, bool value, ValueChanged<bool> onChange) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: context.c.foreground),
          ),
        ),
        SizedBox(
          height: 38,
          child: Transform.scale(
            scale: .80,
            alignment: Alignment.centerRight,
            child: Semantics(
              label: text,
              child: Switch(
                value: value,
                activeTrackColor: context.c.accent,
                activeThumbColor: context.c.surface,
                onChanged: onChange,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _settings(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: c.foreground, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.t('属性配置', 'Properties'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: c.foreground,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _reset,
                style: TextButton.styleFrom(
                  foregroundColor: c.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  context.t('重置', 'Reset'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Choices(
            label: context.t('数据源', 'Data source'),
            labels: [
              context.t('本地列表', 'Local'),
              context.t('模拟延迟', 'Delayed'),
              context.t('首次失败', 'Fail once'),
              context.t('空结果', 'Empty'),
            ],
            index: _data.index,
            cols: 2,
            change: (i) => setState(() {
              _data = _Data.values[i];
              _failed = false;
            }),
          ),
          const SizedBox(height: 20),
          _Choices(
            label: context.t('交互状态', 'State'),
            labels: [
              context.t('正常', 'Default'),
              context.t('只读', 'Read only'),
              context.t('禁用', 'Disabled'),
            ],
            index: _mode.index,
            cols: 3,
            change: (i) => setState(() => _mode = _Mode.values[i]),
          ),
          const SizedBox(height: 20),
          _Choices(
            label: context.t('显示密度', 'Density'),
            labels: [
              context.t('紧凑', 'Compact'),
              context.t('舒适', 'Comfortable'),
            ],
            index: _density.index,
            cols: 2,
            change: (i) => setState(() => _density = WbDensity.values[i]),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 10),
            child: Divider(height: 1, color: context.line),
          ),
          _toggle(
            context.t('允许清除', 'Allow clearing'),
            _clear,
            (v) => setState(() => _clear = v),
          ),
          _toggle(
            context.t('自定义选项', 'Custom options'),
            _avatars,
            (v) => setState(() => _avatars = v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitleBlock(
          title: context.t('选择器', 'Select'),
          api: 'WbSelect',
          description: context.t(
            '从列表中搜索并选择一项，支持异步加载、键盘导航和自定义选项。',
            'Search and select one item with async loading, keyboard navigation and custom options.',
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: context.line),
          ),
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, box) {
                  if (box.maxWidth < 780 || scale > 1.3) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: (_showCode ? 520 : 462) * scale.clamp(1, 2),
                          child: _stage(context),
                        ),
                        Divider(height: 1, color: context.line),
                        _settings(context),
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _stage(context)),
                        VerticalDivider(width: 1, color: context.line),
                        SizedBox(width: 310, child: _settings(context)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Wrap(
          spacing: 28,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.keyboard_outlined, size: 20, color: c.muted),
                const SizedBox(width: 8),
                Text(
                  context.t('键盘操作', 'Keyboard'),
                  style: TextStyle(
                    color: c.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            for (final pair in [
              (['↑', '↓'], context.t('移动', 'Move')),
              (['Enter'], context.t('打开或确认', 'Open or select')),
              (['Esc'], context.t('取消', 'Cancel')),
              (['Tab'], context.t('移至下一项', 'Next field')),
              (['Del'], context.t('清除', 'Clear')),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final key in pair.$1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 2,
                        horizontal: 7,
                      ),
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: c.canvas,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: context.line),
                      ),
                      child: Text(
                        key,
                        style: TextStyle(
                          color: c.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(pair.$2, style: TextStyle(color: c.muted, fontSize: 13)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices({
    required this.label,
    required this.labels,
    required this.index,
    required this.change,
    required this.cols,
  });
  final String label;
  final List<String> labels;
  final int index, cols;
  final ValueChanged<int> change;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: c.foreground,
          ),
        ),
        const SizedBox(height: 9),
        for (var i = 0; i < labels.length; i += cols)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 7),
            child: Row(
              children: [
                for (var j = i; j < i + cols; j++) ...[
                  if (j > i) const SizedBox(width: 7),
                  Expanded(
                    child: Semantics(
                      selected: index == j,
                      button: true,
                      child: Material(
                        color: index == j ? c.highlight : c.surface,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            color: index == j ? c.accent : c.border,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: InkWell(
                          onTap: () => change(j),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 2,
                            ),
                            child: Text(
                              labels[j],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: index == j ? c.accent : c.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
