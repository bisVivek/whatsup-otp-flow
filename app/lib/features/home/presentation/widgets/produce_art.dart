import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../domain/grocery.dart';

/// A drawing of [produce], centred and as large as fits a square in the
/// space given. Decorative: screen readers skip it.
class ProduceArt extends StatelessWidget {
  const ProduceArt(this.produce, {super.key, this.shadow = true});

  final Produce produce;

  /// A soft contact shadow under it.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: CustomPaint(painter: _ProducePainter(produce, shadow)),
        ),
      ),
    );
  }
}

/// A leaf, for the bits that drift around the home carousel.
class LeafArt extends StatelessWidget {
  const LeafArt({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.expand(child: CustomPaint(painter: _LeafPainter(color))),
    );
  }
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 100;
    canvas.scale(s);
    final leaf = Path()
      ..moveTo(10, 90)
      ..cubicTo(0, 40, 40, 4, 92, 8)
      ..cubicTo(96, 60, 60, 96, 10, 90)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(14, 86)
        ..quadraticBezierTo(46, 50, 86, 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x40FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_LeafPainter old) => old.color != color;
}

class _ProducePainter extends CustomPainter {
  const _ProducePainter(this.produce, this.shadow);

  final Produce produce;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    // Everything is drawn in a 100 × 100 box.
    final s = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2);
    canvas.scale(s);
    if (shadow) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 95), width: 60, height: 8),
        Paint()
          ..color = const Color(0x33162A10)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    switch (produce) {
      case Produce.avocado:
        _avocado(canvas);
      case Produce.mango:
        _mango(canvas);
      case Produce.strawberry:
        _strawberry(canvas);
      case Produce.lemon:
        _lemon(canvas);
      case Produce.tomato:
        _tomato(canvas);
      case Produce.carrot:
        _carrot(canvas);
      case Produce.brinjal:
        _brinjal(canvas);
      case Produce.milk:
        _milk(canvas);
      case Produce.eggs:
        _eggs(canvas);
      case Produce.bread:
        _bread(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ProducePainter old) =>
      old.produce != produce || old.shadow != shadow;
}

// ── helpers ───────────────────────────────────────────

const _leafGreen = Color(0xFF3FA02E);
const _stemGreen = Color(0xFF2F7A22);

Paint _radial(Offset c, double r, List<Color> colors, [List<double>? stops]) =>
    Paint()..shader = ui.Gradient.radial(c, r, colors, stops);

Paint _linear(Offset a, Offset b, List<Color> colors, [List<double>? stops]) =>
    Paint()..shader = ui.Gradient.linear(a, b, colors, stops);

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..color = color;

/// A soft white highlight.
void _gloss(Canvas c, Offset at, double w, double h, double angle, double a) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(angle);
  c.drawOval(
    Rect.fromCenter(center: Offset.zero, width: w, height: h),
    Paint()
      ..color = Color.fromRGBO(255, 255, 255, a)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
  c.restore();
}

/// [path] scaled by [k] about ([cx], [cy]).
Path _scaled(Path path, double k, double cx, double cy) => path.transform(
  Float64List.fromList([
    k, 0, 0, 0, //
    0, k, 0, 0,
    0, 0, 1, 0,
    cx - k * cx, cy - k * cy, 0, 1,
  ]),
);

/// A star of leaves, squashed vertically, like a fruit's calyx.
Path _star(Offset c, int points, double outer, double inner, double squash) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / points;
    final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r * squash);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

void _turn(Canvas c, Offset about, double angle) {
  c.translate(about.dx, about.dy);
  c.rotate(angle);
  c.translate(-about.dx, -about.dy);
}

// ── produce ───────────────────────────────────────────

void _avocado(Canvas c) {
  final skin = Path()
    ..moveTo(50, 6)
    ..cubicTo(64, 6, 68, 24, 72, 36)
    ..cubicTo(84, 52, 88, 64, 86, 74)
    ..cubicTo(83, 90, 68, 96, 50, 96)
    ..cubicTo(32, 96, 17, 90, 14, 74)
    ..cubicTo(12, 64, 16, 52, 28, 36)
    ..cubicTo(32, 24, 36, 6, 50, 6)
    ..close();
  c.drawPath(
    skin,
    _linear(const Offset(30, 10), const Offset(70, 96), const [
      Color(0xFF4C7A26),
      Color(0xFF223D0F),
    ]),
  );
  c.drawPath(
    _scaled(skin, 0.84, 50, 60),
    _radial(
      const Offset(50, 64),
      44,
      const [Color(0xFFF4F2AE), Color(0xFFD5E37F), Color(0xFF8EBF4A)],
      const [0, 0.55, 1],
    ),
  );
  c.drawCircle(
    const Offset(50, 67),
    15,
    _radial(const Offset(45, 62), 19, const [
      Color(0xFFAE7133),
      Color(0xFF6B3D14),
    ]),
  );
  _gloss(c, const Offset(45, 61), 8, 4.5, -0.4, 0.45);
  _gloss(c, const Offset(34, 40), 4, 14, 0.5, 0.25);
}

void _mango(Canvas c) {
  final body = Path()
    ..moveTo(30, 24)
    ..cubicTo(48, 10, 78, 16, 86, 40)
    ..cubicTo(94, 64, 80, 92, 52, 94)
    ..cubicTo(26, 96, 10, 78, 12, 58)
    ..cubicTo(13, 42, 18, 32, 30, 24)
    ..close();
  c.drawPath(
    body,
    _radial(
      const Offset(40, 62),
      58,
      const [Color(0xFFFFDA52), Color(0xFFFFB431), Color(0xFFEE6A28)],
      const [0, 0.55, 1],
    ),
  );
  c.save();
  c.clipPath(body);
  c.drawCircle(
    const Offset(76, 32),
    30,
    _radial(const Offset(76, 32), 30, const [
      Color(0xA6E6432C),
      Color(0x00E6432C),
    ]),
  );
  c.restore();
  _gloss(c, const Offset(36, 44), 13, 6, -0.6, 0.4);
  c.drawLine(
    const Offset(33, 23),
    const Offset(30, 12),
    _stroke(const Color(0xFF5A3A1A), 3),
  );
  final leaf = Path()
    ..moveTo(31, 14)
    ..cubicTo(40, 0, 60, 0, 72, 6)
    ..cubicTo(60, 14, 44, 18, 31, 14)
    ..close();
  c.drawPath(
    leaf,
    _linear(const Offset(31, 14), const Offset(72, 6), const [
      Color(0xFF3A8A28),
      Color(0xFF62B843),
    ]),
  );
  c.drawPath(
    Path()
      ..moveTo(34, 13)
      ..quadraticBezierTo(50, 6, 68, 7),
    _stroke(const Color(0x66FFFFFF), 1.2),
  );
}

void _strawberry(Canvas c) {
  final body = Path()
    ..moveTo(50, 95)
    ..cubicTo(30, 88, 12, 64, 13, 44)
    ..cubicTo(14, 28, 30, 22, 50, 27)
    ..cubicTo(70, 22, 86, 28, 87, 44)
    ..cubicTo(88, 64, 70, 88, 50, 95)
    ..close();
  c.drawPath(
    body,
    _radial(
      const Offset(42, 46),
      58,
      const [Color(0xFFFF5D69), Color(0xFFE3202F), Color(0xFFA30E21)],
      const [0, 0.55, 1],
    ),
  );
  final seed = Paint()..color = const Color(0xF2FFE7A0);
  for (var row = 0; row < 7; row++) {
    final y = 38 + row * 8.5;
    for (var x = 20.0 + (row.isOdd ? 6 : 0); x <= 80; x += 12) {
      if (!body.contains(Offset(x, y + 3))) continue;
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 2.4, height: 3.6),
        seed,
      );
    }
  }
  _gloss(c, const Offset(34, 44), 10, 5, -0.6, 0.35);
  c.drawLine(
    const Offset(50, 24),
    const Offset(51, 11),
    _stroke(_stemGreen, 3),
  );
  c.drawPath(
    _star(const Offset(50, 27), 6, 19, 6, 0.55),
    Paint()..color = _leafGreen,
  );
  c.drawCircle(const Offset(50, 26), 3.5, Paint()..color = _stemGreen);
}

void _lemon(Canvas c) {
  c.save();
  _turn(c, const Offset(50, 56), -0.32);
  final body = Path()
    ..moveTo(10, 56)
    ..cubicTo(12, 52, 15, 50, 18, 48)
    ..cubicTo(24, 32, 40, 28, 50, 28)
    ..cubicTo(60, 28, 76, 32, 82, 48)
    ..cubicTo(85, 50, 88, 52, 90, 56)
    ..cubicTo(88, 60, 85, 62, 82, 64)
    ..cubicTo(76, 80, 60, 84, 50, 84)
    ..cubicTo(40, 84, 24, 80, 18, 64)
    ..cubicTo(15, 62, 12, 60, 10, 56)
    ..close();
  c.drawPath(
    body,
    _radial(
      const Offset(40, 48),
      54,
      const [Color(0xFFFFF7A4), Color(0xFFFFDC33), Color(0xFFE4AF12)],
      const [0, 0.55, 1],
    ),
  );
  final pore = Paint()..color = const Color(0x14704800);
  for (final p in const [
    Offset(30, 60),
    Offset(44, 70),
    Offset(60, 66),
    Offset(70, 52),
    Offset(56, 40),
    Offset(36, 48),
    Offset(66, 74),
  ]) {
    c.drawCircle(p, 1.1, pore);
  }
  _gloss(c, const Offset(38, 44), 16, 5, -0.1, 0.55);
  final leaf = Path()
    ..moveTo(60, 31)
    ..cubicTo(64, 16, 80, 8, 94, 12)
    ..cubicTo(88, 26, 74, 33, 60, 31)
    ..close();
  c.drawPath(leaf, Paint()..color = const Color(0xFF4AA23A));
  c.drawPath(
    Path()
      ..moveTo(62, 30)
      ..quadraticBezierTo(76, 20, 90, 13),
    _stroke(const Color(0x59FFFFFF), 1.2),
  );
  c.restore();
}

void _tomato(Canvas c) {
  final body = Path()
    ..moveTo(50, 28)
    ..cubicTo(76, 22, 92, 42, 90, 62)
    ..cubicTo(88, 84, 70, 94, 50, 94)
    ..cubicTo(30, 94, 12, 84, 10, 62)
    ..cubicTo(8, 42, 24, 22, 50, 28)
    ..close();
  c.drawPath(
    body,
    _radial(
      const Offset(38, 50),
      62,
      const [Color(0xFFFF8662), Color(0xFFF03C25), Color(0xFFB01B13)],
      const [0, 0.55, 1],
    ),
  );
  final lobe = _stroke(const Color(0x1F000000), 2);
  c.drawPath(
    Path()
      ..moveTo(44, 32)
      ..quadraticBezierTo(34, 50, 38, 72),
    lobe,
  );
  c.drawPath(
    Path()
      ..moveTo(58, 32)
      ..quadraticBezierTo(70, 50, 64, 74),
    lobe,
  );
  _gloss(c, const Offset(32, 48), 13, 7, -0.6, 0.42);
  c.drawPath(
    _star(const Offset(50, 30), 5, 20, 6, 0.5),
    Paint()..color = _leafGreen,
  );
  c.drawLine(
    const Offset(50, 29),
    const Offset(53, 15),
    _stroke(_stemGreen, 3.5),
  );
}

void _carrot(Canvas c) {
  c.save();
  _turn(c, const Offset(50, 52), 0.5);
  c.drawPath(
    Path()
      ..moveTo(48, 30)
      ..cubicTo(40, 20, 30, 10, 30, 2)
      ..cubicTo(38, 6, 46, 16, 50, 28)
      ..close(),
    Paint()..color = const Color(0xFF3B952C),
  );
  c.drawPath(
    Path()
      ..moveTo(52, 30)
      ..cubicTo(60, 20, 70, 12, 74, 4)
      ..cubicTo(72, 14, 62, 24, 54, 31)
      ..close(),
    Paint()..color = const Color(0xFF3B952C),
  );
  c.drawPath(
    Path()
      ..moveTo(49, 30)
      ..cubicTo(47, 18, 49, 8, 53, 0)
      ..cubicTo(58, 10, 56, 20, 52, 30)
      ..close(),
    Paint()..color = const Color(0xFF52B83C),
  );
  final body = Path()
    ..moveTo(37, 33)
    ..cubicTo(37, 25, 63, 25, 63, 33)
    ..cubicTo(63, 52, 56, 74, 51, 95)
    ..quadraticBezierTo(50, 98, 49, 95)
    ..cubicTo(44, 74, 37, 52, 37, 33)
    ..close();
  c.drawPath(
    body,
    _linear(
      const Offset(37, 0),
      const Offset(63, 0),
      const [Color(0xFFE56C1C), Color(0xFFFFA64B), Color(0xFFD95F17)],
      const [0, 0.42, 1],
    ),
  );
  final ridge = _stroke(const Color(0x8CC0501A), 1.6);
  for (final (y, left) in const [
    (42.0, true),
    (51.0, false),
    (60.0, true),
    (69.0, false),
    (78.0, true),
  ]) {
    final w = 13 * math.pow(1 - (y - 33) / 64, 0.9);
    if (left) {
      c.drawLine(Offset(50 - w + 1, y), Offset(50 - w * 0.15, y + 1.4), ridge);
    } else {
      c.drawLine(Offset(50 + w - 1, y), Offset(50 + w * 0.15, y + 1.4), ridge);
    }
  }
  _gloss(c, const Offset(44, 48), 3, 16, 0, 0.35);
  c.restore();
}

void _brinjal(Canvas c) {
  c.save();
  _turn(c, const Offset(50, 56), -0.35);
  final body = Path()
    ..moveTo(42, 32)
    ..cubicTo(56, 26, 66, 34, 66, 46)
    ..cubicTo(68, 60, 78, 68, 77, 82)
    ..cubicTo(76, 94, 60, 99, 47, 95)
    ..cubicTo(32, 91, 26, 77, 32, 63)
    ..cubicTo(36, 53, 32, 38, 42, 32)
    ..close();
  c.drawPath(
    body,
    _radial(
      const Offset(44, 62),
      48,
      const [Color(0xFF8E4FC2), Color(0xFF5D298B), Color(0xFF33104B)],
      const [0, 0.55, 1],
    ),
  );
  _gloss(c, const Offset(42, 62), 4.5, 18, 0.25, 0.35);
  c.drawLine(
    const Offset(50, 30),
    const Offset(56, 12),
    _stroke(const Color(0xFF3E7A24), 5),
  );
  c.drawPath(
    Path()
      ..moveTo(33, 41)
      ..cubicTo(37, 25, 59, 23, 65, 41)
      ..cubicTo(59, 35, 55, 45, 50, 37)
      ..cubicTo(45, 45, 40, 35, 33, 41)
      ..close(),
    Paint()..color = const Color(0xFF4E9A2E),
  );
  c.restore();
}

void _milk(Canvas c) {
  final body = Path()
    ..moveTo(40, 20)
    ..lineTo(60, 20)
    ..lineTo(60, 30)
    ..cubicTo(60, 36, 72, 38, 72, 48)
    ..lineTo(72, 86)
    ..cubicTo(72, 92, 68, 94, 64, 94)
    ..lineTo(36, 94)
    ..cubicTo(32, 94, 28, 92, 28, 86)
    ..lineTo(28, 48)
    ..cubicTo(28, 38, 40, 36, 40, 30)
    ..close();
  c.drawPath(
    body,
    _linear(
      const Offset(28, 0),
      const Offset(72, 0),
      const [Color(0xFFEEF2F5), Color(0xFFFFFFFF), Color(0xFFDDE4E9)],
      const [0, 0.4, 1],
    ),
  );
  c.save();
  c.clipPath(body);
  c.drawRect(
    const Rect.fromLTRB(28, 54, 72, 78),
    Paint()..color = const Color(0xFF108A00),
  );
  c.restore();
  c.drawPath(
    Path()
      ..moveTo(50, 58)
      ..cubicTo(53, 62, 56, 65, 56, 68.5)
      ..cubicTo(56, 72, 53, 74.5, 50, 74.5)
      ..cubicTo(47, 74.5, 44, 72, 44, 68.5)
      ..cubicTo(44, 65, 47, 62, 50, 58)
      ..close(),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  c.drawPath(body, _stroke(const Color(0x1F000000), 1.2));
  c.drawRRect(
    RRect.fromLTRBR(38, 9, 62, 21, const Radius.circular(3)),
    Paint()..color = const Color(0xFF0A5C00),
  );
  final ridge = _stroke(const Color(0x40FFFFFF), 1);
  for (final x in const [43.0, 48.0, 53.0, 58.0]) {
    c.drawLine(Offset(x, 11), Offset(x, 19), ridge);
  }
  c.drawRRect(
    RRect.fromLTRBR(32, 44, 36, 86, const Radius.circular(2)),
    Paint()..color = const Color(0x8CFFFFFF),
  );
}

Path _egg(double cx, double cy, double w, double h) => Path()
  ..moveTo(cx, cy - h / 2)
  ..cubicTo(
    cx + .42 * w,
    cy - h / 2,
    cx + w / 2,
    cy + .02 * h,
    cx + w / 2,
    cy + .14 * h,
  )
  ..cubicTo(cx + w / 2, cy + .40 * h, cx + .26 * w, cy + h / 2, cx, cy + h / 2)
  ..cubicTo(
    cx - .26 * w,
    cy + h / 2,
    cx - w / 2,
    cy + .40 * h,
    cx - w / 2,
    cy + .14 * h,
  )
  ..cubicTo(cx - w / 2, cy + .02 * h, cx - .42 * w, cy - h / 2, cx, cy - h / 2)
  ..close();

void _eggs(Canvas c) {
  c.drawPath(
    _egg(36, 50, 40, 52),
    _radial(const Offset(30, 42), 36, const [
      Color(0xFFFFF2E0),
      Color(0xFFE3BF90),
    ]),
  );
  _gloss(c, const Offset(29, 40), 6, 10, 0.3, 0.6);
  c.drawPath(
    _egg(62, 60, 42, 54),
    _radial(const Offset(56, 52), 38, const [
      Color(0xFFFFFBF5),
      Color(0xFFE9D5B8),
    ]),
  );
  _gloss(c, const Offset(55, 50), 6, 11, 0.3, 0.7);
}

void _bread(Canvas c) {
  final body = Path()
    ..moveTo(12, 58)
    ..cubicTo(12, 32, 30, 24, 50, 24)
    ..cubicTo(70, 24, 88, 32, 88, 58)
    ..lineTo(86, 84)
    ..cubicTo(86, 90, 82, 92, 76, 92)
    ..lineTo(24, 92)
    ..cubicTo(18, 92, 14, 90, 14, 84)
    ..close();
  c.drawPath(
    body,
    _linear(
      const Offset(0, 24),
      const Offset(0, 92),
      const [Color(0xFFE9A85A), Color(0xFFD08638), Color(0xFFAF6322)],
      const [0, 0.5, 1],
    ),
  );
  c.save();
  c.clipPath(body);
  c.drawRect(
    const Rect.fromLTRB(10, 80, 90, 94),
    Paint()..color = const Color(0x22000000),
  );
  c.restore();
  final score = _stroke(const Color(0xD9F7D9A3), 3.2);
  c.drawLine(const Offset(28, 48), const Offset(38, 37), score);
  c.drawLine(const Offset(45, 45), const Offset(55, 34), score);
  c.drawLine(const Offset(62, 48), const Offset(72, 37), score);
  final flour = Paint()..color = const Color(0x8CFFFFFF);
  for (final p in const [
    Offset(34, 32),
    Offset(52, 29),
    Offset(66, 33),
    Offset(42, 52),
    Offset(70, 56),
  ]) {
    c.drawCircle(p, 1.2, flour);
  }
  _gloss(c, const Offset(32, 40), 14, 5, -0.5, 0.3);
}
