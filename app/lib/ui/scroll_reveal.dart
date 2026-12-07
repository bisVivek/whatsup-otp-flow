import 'package:flutter/widgets.dart';

/// Put around a scroll view whose [ScrollReveal]s should also look again
/// when its size changes, not only when it scrolls: a page that arrives
/// with the keyboard still up is short until the keyboard goes down.
class ScrollRevealArea extends StatefulWidget {
  const ScrollRevealArea({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollRevealArea> createState() => _ScrollRevealAreaState();
}

class _ScrollRevealAreaState extends State<ScrollRevealArea> {
  final _resized = ValueNotifier<int>(0);

  @override
  void dispose() {
    _resized.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _resized.value++;
        return false;
      },
      child: _ResizeScope(resized: _resized, child: widget.child),
    );
  }
}

class _ResizeScope extends InheritedWidget {
  const _ResizeScope({required this.resized, required super.child});

  final Listenable resized;

  @override
  bool updateShouldNotify(_ResizeScope old) => resized != old.resized;
}

/// Plays an animation (0 → 1) once, the first time this widget scrolls into
/// view: its top above [at] of the viewport's height. [builder] gets that
/// animation to stagger its pieces with (see `Reveal`). With reduce motion
/// it starts at the end.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({
    super.key,
    required this.builder,
    this.duration = const Duration(milliseconds: 1100),
    this.at = 0.88,
    this.onShown,
  });

  final Widget Function(BuildContext context, Animation<double> animation)
  builder;
  final Duration duration;
  final double at;

  /// Called once, when it first comes into view.
  final VoidCallback? onShown;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  ScrollPosition? _position;
  Listenable? _resized;
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_scrolled);
      _position = position?..addListener(_scrolled);
    }
    final resized = context
        .dependOnInheritedWidgetOfExactType<_ResizeScope>()
        ?.resized;
    if (resized != _resized) {
      _resized?.removeListener(_scrolled);
      _resized = resized?..addListener(_scrolled);
    }
    _scrolled();
  }

  bool _pending = false;

  // The offset changes before layout; look once the frame is laid out, or a
  // jump that ends the scrolling would be measured against the old layout.
  void _scrolled() {
    if (_shown || _pending) return;
    _pending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pending = false;
      _check();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _check() {
    if (_shown || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (box == null || !box.attached || viewport is! RenderBox) return;
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    if (top > viewport.size.height * widget.at) return;
    _shown = true;
    _position?.removeListener(_scrolled);
    _resized?.removeListener(_scrolled);
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward();
    }
    widget.onShown?.call();
  }

  @override
  void dispose() {
    _position?.removeListener(_scrolled);
    _resized?.removeListener(_scrolled);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ctrl);
}

/// Lines of text that each slide up out of a slot, one just after the
/// other, as [animation] runs.
class LineRise extends StatelessWidget {
  const LineRise({
    super.key,
    required this.lines,
    required this.style,
    required this.animation,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final List<String> lines;
  final TextStyle style;
  final Animation<double> animation;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: lines.join(' '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        children: [
          for (var i = 0; i < lines.length; i++)
            ClipRect(
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final t = Interval(
                    0.07 * i,
                    0.75 + 0.07 * i,
                    curve: const Cubic(0.22, 0.8, 0.24, 1),
                  ).transform(animation.value.clamp(0.0, 1.0));
                  return FractionalTranslation(
                    translation: Offset(0, 1.25 * (1 - t)),
                    child: child,
                  );
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: (style.fontSize ?? 30) * 0.06,
                  ),
                  child: Text(lines[i], style: style),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
