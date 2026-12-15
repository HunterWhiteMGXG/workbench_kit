import 'package:material_ui/material_ui.dart';
import 'package:workbench_kit/workbench_kit.dart';

const kitTag = 'v0.2.0-rc.4';

extension GalleryContext on BuildContext {
  String t(String zh, String en) =>
      Localizations.localeOf(this).languageCode == 'zh' ? zh : en;
  WbColors get c => WbTheme.of(this).colors;
  bool get dark => Theme.of(this).brightness == Brightness.dark;
  Color get line => Color.lerp(c.surface, c.border, .68)!;
}

class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 720 ? 16 : 40,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: child,
      ),
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(34, 28),
    painter: _BrandPainter(color ?? context.c.accent),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.large = false});
  final bool large;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const BrandMark(),
      SizedBox(width: large ? 13 : 9),
      Text(
        'Workbench Kit',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: large ? 22 : 18,
          letterSpacing: large ? 0 : -.6,
          color: context.c.foreground,
        ),
      ),
    ],
  );
}

class _BrandPainter extends CustomPainter {
  const _BrandPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..color = color;
    final shape = Path()
      ..moveTo(0, 3)
      ..lineTo(7, 3)
      ..lineTo(11.5, 17)
      ..lineTo(16, 3)
      ..lineTo(22.5, 3)
      ..lineTo(15.5, 25)
      ..lineTo(8, 25)
      ..close();
    canvas.drawPath(shape, brush);
    canvas.drawPath(
      Path()
        ..moveTo(18, 25)
        ..lineTo(25, 3)
        ..lineTo(32, 3)
        ..lineTo(25, 25)
        ..close(),
      brush
        ..color = color == Colors.white
            ? color
            : Color.lerp(color, const Color(0xff85baff), .6)!,
    );
  }

  @override
  bool shouldRepaint(_BrandPainter oldDelegate) => oldDelegate.color != color;
}

class TitleBlock extends StatelessWidget {
  const TitleBlock({
    super.key,
    required this.title,
    required this.description,
    this.api,
  });
  final String title, description;
  final String? api;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 30,
              height: 1.3,
              fontWeight: FontWeight.w700,
              letterSpacing: -.7,
              color: context.c.foreground,
            ),
          ),
          if (api != null)
            Container(
              decoration: BoxDecoration(
                color: context.c.highlight,
                borderRadius: BorderRadius.circular(6),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: Text(
                api!,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: const ['WorkbenchSC'],
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: context.c.accent,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        description,
        style: TextStyle(color: context.c.muted, fontSize: 14, height: 1.6),
      ),
      const SizedBox(height: 26),
    ],
  );
}

class DesignGallery extends StatelessWidget {
  const DesignGallery({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = WbTheme.of(context);
    final c = theme.colors;
    final colors = {
      'accent': c.accent,
      'highlight': c.highlight,
      'foreground': c.foreground,
      'muted': c.muted,
      'surface': c.surface,
      'canvas': c.canvas,
      'border': c.border,
      'error': c.error,
    };
    Widget section(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 8),
      child: Text(text, style: theme.title.copyWith(color: c.foreground)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitleBlock(
          title: context.t('设计系统', 'Design system'),
          api: 'WbTheme',
          description: context.t(
            '切换明暗模式，查看组件正在使用的颜色、字号与间距。',
            'Switch themes to inspect the colors, typography and spacing in use.',
          ),
        ),
        section(context.t('语义色彩', 'Semantic colors')),
        LayoutBuilder(
          builder: (context, box) {
            final count = box.maxWidth > 680 ? 4 : 2;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final color in colors.entries)
                  Container(
                    width: (box.maxWidth - 14 * (count - 1)) / count,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 64,
                          child: ColoredBox(color: color.value),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            children: [
                              Text(
                                color.key,
                                style: TextStyle(
                                  color: c.foreground,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SelectionArea(
                                child: Text(
                                  '#${color.value.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
                                  style: TextStyle(
                                    color: c.muted,
                                    fontSize: 13,
                                  ),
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
          },
        ),
        const SizedBox(height: 24),
        section(context.t('文字样式', 'Typography')),
        for (final row in [
          (theme.title, 'title'),
          (theme.body, 'body'),
          (theme.caption, 'caption'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    '${row.$2}  ${row.$1.fontSize!.round()} px',
                    style: theme.caption.copyWith(color: c.muted),
                  ),
                ),
                Expanded(
                  child: Text(
                    context.t(
                      '项目资源 · Workbench Kit',
                      'Project assets · Workbench Kit',
                    ),
                    style: row.$1.copyWith(color: c.foreground),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        section(context.t('间距与行高', 'Spacing and row heights')),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            for (final n in [
              theme.unit,
              theme.unit * 2,
              theme.unit * 3,
              theme.unit * 4,
              ...WbDensity.values.map((e) => e.height),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: n,
                    height: n,
                    child: ColoredBox(color: c.accent),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${n.round()} px',
                    style: theme.caption.copyWith(color: c.muted),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
