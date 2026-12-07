import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

/// Sends a copy of [child] from [from] (global) in an arc into the widget
/// at [to], shrinking as it goes, like dropping it in the basket. The future
/// completes when it lands; straight away with reduce motion.
Future<void> flyToCart(
  BuildContext context, {
  required Rect from,
  required GlobalKey to,
  required Widget child,
  Duration delay = Duration.zero,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final target = to.currentContext?.findRenderObject();
  if (MediaQuery.disableAnimationsOf(context) ||
      overlay == null ||
      target is! RenderBox ||
      !target.attached) {
    return Future.value();
  }
  final end = target.localToGlobal(target.size.center(Offset.zero));
  final landed = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flyer(
      from: from,
      to: end,
      delay: delay,
      onDone: () {
        entry.remove();
        landed.complete();
      },
      child: child,
    ),
  );
  overlay.insert(entry);
  return landed.future;
}

class _Flyer extends StatefulWidget {
  const _Flyer({
    required this.from,
    required this.to,
    required this.delay,
    required this.onDone,
    required this.child,
  });

  final Rect from;
  final Offset to;
  final Duration delay;
  final VoidCallback onDone;
  final Widget child;

  @override
  State<_Flyer> createState() => _FlyerState();
}

class _FlyerState extends State<_Flyer> with SingleTickerProviderStateMixin {
  static const _curve = Cubic(0.5, 0, 0.2, 1);

  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _ctrl.addStatusListener((s) {
      if (s.isCompleted) widget.onDone();
    });
    _wait = Timer(widget.delay, _ctrl.forward);
  }

  @override
  void dispose() {
    _wait?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.from;
    final start = r.center;
    final d = widget.to - start;
    final lift = (0.35 * d.dy.abs() + 60).clamp(0.0, 160.0);
    final k = (30 / r.height).clamp(0.0, 0.2);
    // Up and over: out to a raised midpoint, then down into the basket.
    final mid = start + d * 0.4 - Offset(0, lift);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        child: widget.child,
        builder: (context, child) {
          if (_ctrl.isDismissed) return const SizedBox.shrink();
          final t = _curve.transform(_ctrl.value);
          final Offset at;
          final double scale, turn, opacity;
          if (t < 0.45) {
            final u = t / 0.45;
            at = Offset.lerp(start, mid, u)!;
            scale = lerpDouble(1, 0.45 + k, u)!;
            turn = lerpDouble(0, -10, u)!;
            opacity = 1;
          } else {
            final u = (t - 0.45) / 0.55;
            at = Offset.lerp(mid, widget.to, u)!;
            scale = lerpDouble(0.45 + k, k, u)!;
            turn = lerpDouble(-10, -18, u)!;
            opacity = lerpDouble(1, 0.15, u)!;
          }
          return Stack(
            children: [
              Positioned(
                left: at.dx - r.width / 2,
                top: at.dy - r.height / 2,
                width: r.width,
                height: r.height,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.rotate(
                    angle: turn * 3.1415926535 / 180,
                    child: Transform.scale(scale: scale, child: child),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
