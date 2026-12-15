import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A static illustration painted at the preview's actual size.
class CoverArt extends CustomPainter {
  const CoverArt(this.alternate);
  final bool alternate;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 96);
    const area = Rect.fromLTWH(0, 0, 360, 96);
    final brush = Paint();
    void fill(Path path, int start, int end) {
      brush.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(start), Color(end)],
      ).createShader(area);
      canvas.drawPath(path, brush);
      brush.shader = null;
    }

    fill(
      Path()..addRect(area),
      alternate ? 0xffefacf2 : 0xff5f8cff,
      alternate ? 0xffffd1aa : 0xffc9e7ff,
    );
    brush.color = const Color(0x38ffffff);
    canvas.drawCircle(const Offset(254, 37), 34, brush);
    canvas.drawCircle(
      const Offset(254, 37),
      23,
      brush..color = const Color(0xfffff2cb),
    );
    fill(
      Path()
        ..moveTo(0, 78)
        ..lineTo(46, 52)
        ..lineTo(70, 60)
        ..lineTo(136, 24)
        ..lineTo(148, 31)
        ..lineTo(155, 29)
        ..lineTo(211, 55)
        ..lineTo(231, 49)
        ..lineTo(262, 58)
        ..lineTo(316, 30)
        ..lineTo(360, 47)
        ..lineTo(360, 96)
        ..lineTo(0, 96)
        ..close(),
      alternate ? 0xffc583d6 : 0xff446cef,
      alternate ? 0xfff9a991 : 0xff96b8ff,
    );
    fill(
      Path()
        ..moveTo(0, 29)
        ..lineTo(46, 42)
        ..lineTo(98, 70)
        ..lineTo(167, 51)
        ..lineTo(223, 74)
        ..lineTo(309, 43)
        ..lineTo(338, 47)
        ..lineTo(360, 37)
        ..lineTo(360, 96)
        ..lineTo(0, 96)
        ..close(),
      alternate ? 0xff8045bd : 0xff1834bc,
      alternate ? 0xffe68ead : 0xff567cff,
    );
    fill(
      Path()
        ..moveTo(0, 75)
        ..lineTo(76, 58)
        ..lineTo(124, 78)
        ..lineTo(168, 69)
        ..lineTo(204, 79)
        ..lineTo(258, 60)
        ..lineTo(290, 65)
        ..lineTo(360, 21)
        ..lineTo(360, 96)
        ..lineTo(0, 96)
        ..close(),
      alternate ? 0xff463391 : 0xff132a91,
      alternate ? 0xff9f55ac : 0xff315bee,
    );
    fill(
      Path()
        ..moveTo(0, 50)
        ..lineTo(76, 78)
        ..lineTo(126, 83)
        ..lineTo(151, 96)
        ..lineTo(0, 96)
        ..close(),
      alternate ? 0xff2e257e : 0xff102277,
      alternate ? 0xff76389c : 0xff2142bc,
    );
    for (final offset in const [
      Offset(185, 23),
      Offset(198, 18),
      Offset(201, 26),
    ]) {
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(2, -.4, 4, 2)
          ..quadraticBezierTo(5, -1, 8, -1),
        brush
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xbf183e89),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CoverArt oldDelegate) =>
      oldDelegate.alternate != alternate;
}

class DotGrid extends CustomPainter {
  const DotGrid(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..color = color;
    for (var y = 10.0; y < size.height; y += 18) {
      for (var x = 10.0; x < size.width; x += 18) {
        canvas.drawCircle(Offset(x, y), math.max(.8, size.width / 950), brush);
      }
    }
  }

  @override
  bool shouldRepaint(DotGrid oldDelegate) => oldDelegate.color != color;
}
