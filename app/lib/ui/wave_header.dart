import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/theme/app_theme.dart';

/// Brand green panel at the top of a screen with a curved bottom edge: low
/// on the left, dipping past the middle, then rising steeply to the right.
/// It runs under the status bar, so it also switches the status bar icons
/// to white.
///
/// [child] is laid out below the status bar with [padding] around it, in a
/// panel [height] tall plus the status bar inset.
///
/// Pass [reveal] to animate the entrance: at 0 the panel covers the whole
/// screen; as it runs to 1 the panel rises with a circular-arc edge, and in
/// the second half the arc flows into the resting wave. The panel paints
/// beyond its own box while it does, so content below it should stay hidden
/// until the edge has passed (see `Reveal`).
class WaveHeader extends StatelessWidget {
  const WaveHeader({
    super.key,
    required this.child,
    this.height = 230,
    this.color = BrandColors.green,
    this.padding = const EdgeInsets.fromLTRB(28, 20, 28, 0),
    this.reveal,
  });

  final Widget child;
  final double height;
  final Color color;
  final EdgeInsets padding;
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        height: top + height,
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _WavePainter(
                  progress: reveal ?? kAlwaysCompleteAnimation,
                  color: color,
                  coverHeight: screenHeight,
                ),
              ),
            ),
            Padding(
              padding: padding.add(EdgeInsets.only(top: top)),
              child: Align(alignment: Alignment.topLeft, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// The panel's bottom edge as two cubic Béziers:
/// [start] → ([c1], [c2]) → [mid] → ([c3], [c4]) → [end].
/// The wave and the arc share this form, so one can be lerped into the other.
class _Edge {
  const _Edge(
    this.start,
    this.c1,
    this.c2,
    this.mid,
    this.c3,
    this.c4,
    this.end,
  );

  final Offset start, c1, c2, mid, c3, c4, end;

  /// The resting wave in a panel [size].
  factory _Edge.wave(Size size) {
    final w = size.width;
    final h = size.height;
    return _Edge(
      Offset(0, h * 0.8),
      // Gentle fall from the left edge to the lowest point, left of centre…
      Offset(w * 0.1, h * 0.95),
      Offset(w * 0.24, h),
      Offset(w * 0.4, h),
      // …then a long rise that leaves the right edge high.
      Offset(w * 0.64, h),
      Offset(w * 0.86, h * 0.72),
      Offset(w, h * 0.3),
    );
  }

  /// A symmetric arc bulging down, lowest point at [bottom], meeting the
  /// sides [depth] higher.
  factory _Edge.arc(double width, double bottom, double depth) {
    final top = bottom - depth;
    return _Edge(
      Offset(0, top),
      Offset(width * 0.12, top + depth * 0.75),
      Offset(width * 0.3, bottom),
      Offset(width * 0.5, bottom),
      Offset(width * 0.7, bottom),
      Offset(width * 0.88, top + depth * 0.75),
      Offset(width, top),
    );
  }

  static _Edge lerp(_Edge a, _Edge b, double t) => _Edge(
    Offset.lerp(a.start, b.start, t)!,
    Offset.lerp(a.c1, b.c1, t)!,
    Offset.lerp(a.c2, b.c2, t)!,
    Offset.lerp(a.mid, b.mid, t)!,
    Offset.lerp(a.c3, b.c3, t)!,
    Offset.lerp(a.c4, b.c4, t)!,
    Offset.lerp(a.end, b.end, t)!,
  );

  Path toPanel(double width) => Path()
    ..moveTo(0, 0)
    ..lineTo(start.dx, start.dy)
    ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, mid.dx, mid.dy)
    ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, end.dx, end.dy)
    ..lineTo(width, 0)
    ..close();
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.progress,
    required this.color,
    required this.coverHeight,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  /// How far down the panel reaches at the start (the screen height).
  final double coverHeight;

  static const _rise = Curves.easeInOutCubicEmphasized;
  static const _flow = Interval(0.45, 1, curve: Curves.easeOutCubic);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final wave = _Edge.wave(size);
    final _Edge edge;
    if (t >= 1) {
      edge = wave;
    } else {
      // The arc starts deep enough below the screen that its corners still
      // cover the bottom, then rises to the panel's resting bottom.
      final depth = size.height * 0.5;
      final bottom = lerpDouble(
        coverHeight + depth,
        size.height,
        _rise.transform(t),
      )!;
      edge = _Edge.lerp(
        _Edge.arc(size.width, bottom, depth),
        wave,
        _flow.transform(t),
      );
    }
    canvas.drawPath(edge.toPanel(size.width), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.coverHeight != coverHeight;
}
