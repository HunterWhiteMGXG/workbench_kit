import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

import 'gallery.dart';

class Asset {
  Asset(this.id, this.name, this.width, this.height);
  final String id;
  String name, width, height;
}

List<Asset> createAssets() => [
  Asset('cover', 'Cover.png', '1920', '1080'),
  Asset('splash', 'Splash.png', '1080', '1920'),
  Asset('logo', 'Logo.svg', '512', '512'),
  Asset('poster', 'Poster.png', '1080', '1440'),
  Asset('banner', 'Banner.png', '2400', '800'),
  Asset('avatar', 'Avatar.png', '480', '480'),
  Asset('share', 'Share.png', '1200', '630'),
  Asset('icon', 'Icon.svg', '64', '64'),
];

class Artwork extends StatelessWidget {
  const Artwork(this.asset, {super.key});
  final Asset asset;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: asset.id == 'logo'
        ? const ColoredBox(
            color: Color(0xff0b0b0c),
            child: FractionallySizedBox(
              heightFactor: .60,
              child: FittedBox(child: BrandMark(color: Colors.white)),
            ),
          )
        : Image.asset(
            'assets/samples/${asset.id}.jpg',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
  );
}

class AssetGrid extends StatefulWidget {
  const AssetGrid({super.key, required this.readOnly, required this.density});
  final bool readOnly;
  final WbDensity density;
  @override
  State<AssetGrid> createState() => _AssetGridState();
}

class _AssetGridState extends State<AssetGrid> {
  final _assets = createAssets();
  WbGridSelection _selection = const WbGridSelection(
    (row: 3, column: 1),
    (row: 5, column: 2),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final count = _selection.cellCount;
    final compact = widget.density == WbDensity.compact;
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.width >= 1400 && screen.height >= 780;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final small = box.maxWidth < 700;
              final phone = box.maxWidth < 510;
              final header = compact
                  ? 42.0
                  : box.maxHeight < 540
                  ? 46.0
                  : 52.0;
              final height = compact
                  ? 44.0
                  : ((box.maxHeight - header) / _assets.length)
                        .floorToDouble()
                        .clamp(44.0, 66.0);
              final size = phone
                  ? 14.0
                  : small || compact || height < 46
                  ? 15.0
                  : wide
                  ? 19.0
                  : 16.0;
              final scaled = MediaQuery.textScalerOf(context).scale(size);
              final gutter = phone ? 0.0 : math.max(48.0, scaled * 3);
              final available = box.maxWidth - gutter;
              final fileWidth = phone
                  ? math.max(60 + scaled * 6.2, available * .45).floorToDouble()
                  : math
                        .max(142 + scaled * 4, available * .409)
                        .floorToDouble();
              final numberWidth = phone
                  ? math
                        .max(20 + scaled * 3.1, available * .196)
                        .floorToDouble()
                  : math.max(scaled * 7.0, available * .22).floorToDouble();
              final idWidth = math.max(
                math.max(48.0, scaled * 3.4),
                available - fileWidth - 2 * numberWidth,
              );
              final source = _Assets(
                _assets,
                context.t(
                  '请输入 1–16384 的整数',
                  'Enter an integer from 1 to 16384',
                ),
                [
                  WbGridColumn(
                    context.t('文件名', 'File name'),
                    editable: false,
                    width: fileWidth,
                    cellBuilder: (context, cell, text) {
                      final h = phone ? 18.0 : math.min(height - 16, 45.0);
                      return Row(
                        children: [
                          SizedBox(
                            width: h * 2,
                            height: h,
                            child: Artwork(_assets[cell.row]),
                          ),
                          SizedBox(
                            width: phone
                                ? 6
                                : small
                                ? 10
                                : 15,
                          ),
                          Expanded(child: text),
                        ],
                      );
                    },
                  ),
                  WbGridColumn(
                    phone
                        ? context.t('宽度', 'Width')
                        : context.t('宽度 (px)', 'Width (px)'),
                    width: numberWidth,
                  ),
                  WbGridColumn(
                    phone
                        ? context.t('高度', 'Height')
                        : context.t('高度 (px)', 'Height (px)'),
                    width: numberWidth,
                  ),
                  WbGridColumn(
                    'ID',
                    width: idWidth,
                    editable: false,
                    cellBuilder: (_, cell, text) => Text(
                      'A0${cell.row + 1}',
                      style: TextStyle(fontSize: size, color: c.muted),
                    ),
                  ),
                ],
              );
              return WbTheme(
                data: WbTheme.of(context).copyWith(
                  body: TextStyle(
                    fontSize: size,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  colors: c.copyWith(
                    canvas: context.dark ? const Color(0xff262c35) : c.canvas,
                    muted: context.dark ? const Color(0xffc9d1de) : c.muted,
                  ),
                ),
                child: WbDataGrid(
                  label: context.t('素材尺寸', 'Asset sizes'),
                  adapter: source,
                  initialSelection: _selection,
                  onSelectionChanged: (selection) =>
                      setState(() => _selection = selection),
                  showRowNumbers: !phone,
                  rowHeight: height,
                  headerHeight: header,
                  readOnly: widget.readOnly,
                ),
              );
            },
          ),
        ),
        Container(
          constraints: BoxConstraints(minHeight: wide ? 60 : 50),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Color.lerp(c.surface, c.border, .06),
            border: Border(top: BorderSide(color: context.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    context.t('已选 $count 个单元格', '$count cells selected'),
                    style: TextStyle(fontSize: wide ? 16 : 14, color: c.muted),
                  ),
                ),
              ),
              if (!large && MediaQuery.sizeOf(context).width >= 1120)
                for (final (key, label) in [
                  if (!widget.readOnly) ('F2', context.t('编辑', 'Edit')),
                  ('Ctrl C', context.t('复制', 'Copy')),
                  if (!widget.readOnly) ('Ctrl V', context.t('粘贴', 'Paste')),
                  if (!widget.readOnly) ('Esc', context.t('取消', 'Cancel')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: c.muted),
                          ),
                          child: Text(
                            key,
                            style: TextStyle(
                              color: c.foreground,
                              fontSize: wide ? 14 : 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            color: c.muted,
                            fontSize: wide ? 15 : 13,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Assets extends WbGridAdapter {
  _Assets(this.assets, this.invalid, this.columns);
  final List<Asset> assets;
  final String invalid;
  @override
  final List<WbGridColumn> columns;
  @override
  int get rowCount => assets.length;
  @override
  String valueAt(WbGridCell cell) {
    final file = assets[cell.row];
    return [
      file.name,
      file.width,
      file.height,
      'A0${cell.row + 1}',
    ][cell.column];
  }

  @override
  String? validate(WbGridCell cell, String text) {
    final value = int.tryParse(text, radix: 10);
    return value == null || value < 1 || value > 16384 ? invalid : null;
  }

  @override
  void commit(Map<WbGridCell, String> changes) {
    for (final entry in changes.entries) {
      final file = assets[entry.key.row];
      if (entry.key.column == 1) {
        file.width = entry.value;
      } else {
        file.height = entry.value;
      }
    }
  }
}
