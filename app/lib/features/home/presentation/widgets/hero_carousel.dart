import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/letter_title.dart';
import '../../domain/grocery.dart';
import 'produce_art.dart';

/// Dark text on the pale produce colours, in light and dark mode alike.
const heroInk = Color(0xFF14210F);

/// The top of Home: the picks of the day on an arc that you can drag, tap
/// or let turn by itself. The front pick is big; the rest lean away to the
/// sides. Each change floods the background with the pick's colour from the
/// centre out, rolls its name in letter by letter and turns the counter.
///
/// It plays an entrance (the arc sweeps in from the left) and bobs gently
/// while idle. With reduce motion it is still: no entrance, bob, drift or
/// autoplay, and changes are instant.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({
    super.key,
    required this.items,
    required this.height,
    required this.topInset,
    required this.scroll,
    required this.onAdd,
  });

  final List<GroceryItem> items;
  final double height;

  /// Space at the top kept clear for the status bar and the top bar.
  final double topInset;

  /// The page's scroll offset, for the parallax as it scrolls away.
  final ValueListenable<double> scroll;

  /// The add button was pressed; [from] is the front pick's global rect.
  final void Function(GroceryItem item, Rect from) onAdd;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

/// Arc slots by distance from the front (0–4): offset, drop, size, roll and
/// turn. Positions in between are interpolated.
const _dx = <double>[0.0, 245, 452, 660, 860];
const _dy = <double>[0.0, 24, 44, 80, 118];
const _h = <double>[430.0, 330, 312, 296, 280];
const _rz = <double>[0.0, 4, 8, 12, 15];
const _ry = <double>[0.0, 16, 26, 34, 40];

const _glide = Cubic(0.25, 0.75, 0.2, 1);
const _landing = Cubic(0.16, 1, 0.3, 1);
const _revealMs = 420.0;
const _autoEveryMs = 3600.0;

/// Everything that changes frame to frame. Painters and builders listen to
/// it, so a frame doesn't rebuild the whole hero.
class _Frame extends ChangeNotifier {
  double pos = 0;
  double time = 0;
  Color bgFrom = const Color(0xFFFFFFFF);
  Color bgTo = const Color(0xFFFFFFFF);

  /// 0 → 1 while the new colour spreads; 1 when settled.
  double reveal = 1;
  Offset centre = Offset.zero;

  void changed() => notifyListeners();
}

class _Tween {
  _Tween(
    this.from,
    this.to,
    this.t0,
    this.dur,
    this.ease, {
    this.fired = false,
  });

  final double from, to, t0, dur;
  final Curve ease;
  bool fired;
}

class _HeroCarouselState extends State<HeroCarousel>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _frame = _Frame();

  bool _still = false;
  bool _started = false;
  bool _auto = true;
  int _target = 0;
  int _shownJ = 0;
  int _dir = 1;
  _Tween? _tween;
  bool _entering = false;
  double _now = 0;
  double _lastTouch = 0;
  double _revealT0 = -1;

  // Drag state.
  double? _dragPos0;
  double _dragX0 = 0;

  // Geometry of the last layout.
  double _slot = 150;
  double _k = 0.6;
  double _cx = 0;
  double _cy = 0;

  int get _n => widget.items.length;
  int _mod(int j) => ((j % _n) + _n) % _n;
  GroceryItem get _shown => widget.items[_mod(_shownJ)];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = MediaQuery.disableAnimationsOf(context);
    _frame
      ..bgFrom = widget.items.first.tint
      ..bgTo = widget.items.first.tint;
    if (_still) {
      _auto = false;
      _frame.pos = 0;
    } else {
      _frame.pos = -2.6;
      _entering = true;
      _tween = _Tween(-2.6, 0, 0, 1700, _landing, fired: true);
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / 1000;
    final tw = _tween;
    if (tw != null) {
      final x = ((_now - tw.t0) / tw.dur).clamp(0.0, 1.0);
      _frame.pos = ui.lerpDouble(tw.from, tw.to, tw.ease.transform(x))!;
      if (!tw.fired && x >= 0.12) {
        tw.fired = true;
        _swap(tw.to.round());
      }
      if (x >= 1) {
        _frame.pos = tw.to;
        _tween = null;
        _entering = false;
      }
    }
    if (_revealT0 >= 0) {
      final x = (_now - _revealT0) / _revealMs;
      if (x >= 1) {
        _revealT0 = -1;
        _frame
          ..bgFrom = _frame.bgTo
          ..reveal = 1;
      } else {
        _frame.reveal = x;
      }
    }
    if (_auto &&
        !_entering &&
        _tween == null &&
        _dragPos0 == null &&
        _now - _lastTouch > _autoEveryMs) {
      _goTo(_target + 1);
    }
    _frame
      ..time = _now
      ..changed();
  }

  void _touch() => _lastTouch = _now;

  void _goTo(int to, {double? dur}) {
    _touch();
    _entering = false;
    final d = (to - _target).abs();
    _target = to;
    if (_still) {
      _frame.pos = to.toDouble();
      _swap(to);
      _frame.changed();
      return;
    }
    _tween = _Tween(
      _frame.pos,
      to.toDouble(),
      _now,
      dur ?? 650.0 + 160 * math.max(0, d - 1),
      _glide,
    );
  }

  /// The pick at [j] becomes the front one: colour, name and counter.
  void _swap(int j) {
    final before = _mod(_shownJ);
    _dir = j >= _shownJ ? 1 : -1;
    _shownJ = j;
    if (_mod(j) == before) return;
    setState(() {
      // A reveal still running is finished first.
      _frame
        ..bgFrom = _frame.bgTo
        ..bgTo = _shown.tint;
      if (_still) {
        _frame
          ..bgFrom = _frame.bgTo
          ..reveal = 1;
      } else {
        _revealT0 = _now;
        _frame.reveal = 0;
      }
    });
  }

  void _dragStart(DragStartDetails d) {
    _tween = null;
    _entering = false;
    _dragPos0 = _frame.pos;
    _dragX0 = d.globalPosition.dx;
    _touch();
  }

  void _dragUpdate(DragUpdateDetails d) {
    final p0 = _dragPos0;
    if (p0 == null) return;
    _touch();
    _frame.pos = p0 - (d.globalPosition.dx - _dragX0) / _slot;
    if (_still) _frame.changed();
  }

  void _dragEnd(DragEndDetails d) {
    if (_dragPos0 == null) return;
    _dragPos0 = null;
    // A flick carries on for up to two picks.
    final v = -d.velocity.pixelsPerSecond.dx / _slot;
    final to = (_frame.pos + (v * 0.22).clamp(-2.0, 2.0)).round();
    final dur = math.max(
      380.0,
      650 * math.min(1.0, (to - _frame.pos).abs() + 0.35),
    );
    _goTo(to, dur: dur.toDouble());
  }

  void _add() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final size = _h[0] * 0.84 * _k;
    final lift = widget.scroll.value * 0.35;
    final topLeft = box.localToGlobal(
      Offset(_cx - size / 2, _cy - size / 2 + lift),
    );
    _touch();
    widget.onAdd(_shown, topLeft & Size(size, size));
  }

  /// Largest title size at which every pick's longest word fits [width].
  double _titleSize(double width) {
    var size = 54.0;
    for (final item in widget.items) {
      for (final word in item.name.toUpperCase().split(' ')) {
        final tp = TextPainter(
          text: TextSpan(text: word, style: _titleStyle(100)),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
        )..layout();
        size = math.min(size, width * 100 / (tp.width + word.length * 2));
      }
    }
    return size;
  }

  static TextStyle _titleStyle(double size) => AppText.largeTitle.copyWith(
    fontSize: size,
    height: 0.98,
    letterSpacing: -0.02 * size,
    color: heroInk,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = widget.height;
        final titleSize = _titleSize(w - 40);
        const lip = 28.0;
        const controls = 60.0;
        final titleH = titleSize * 0.98 * 2;
        final bottomBlock = lip + 16 + controls + 14 + titleH + 10;
        final arcTop = widget.topInset + 58;
        final arcH = math.max(160.0, h - arcTop - bottomBlock);
        final base = math.min(w * 0.56, arcH * 0.86);
        _k = base / (_h[0] * 0.84);
        _slot = _dx[1] * _k;
        _cx = w / 2;
        _cy = arcTop + arcH / 2;
        _frame.centre = Offset(_cx, _cy);

        final item = _shown;
        return SizedBox(
          height: h,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(child: CustomPaint(painter: _Backdrop(_frame))),
              _Drift(frame: _frame, still: _still),
              Positioned(
                top: widget.topInset + 6,
                right: 18,
                child: _Counter(index: _mod(_shownJ), of: _n),
              ),
              if (!_still)
                Positioned(
                  top: widget.topInset + 14,
                  left: 18,
                  child: _AutoToggle(
                    on: _auto,
                    onTap: () => setState(() {
                      _auto = !_auto;
                      _touch();
                    }),
                  ),
                ),
              // The arc, with drag on the whole band it sits in.
              Positioned.fill(
                child: _Parallax(
                  scroll: widget.scroll,
                  height: h,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: _dragStart,
                    onHorizontalDragUpdate: _dragUpdate,
                    onHorizontalDragEnd: _dragEnd,
                    onHorizontalDragCancel: () => _dragPos0 = null,
                    child: AnimatedBuilder(
                      animation: _frame,
                      builder: (context, _) => Stack(children: _arc()),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: lip + 16 + controls + 14,
                child: _Parallax(
                  scroll: widget.scroll,
                  height: h,
                  rate: 0.2,
                  child: LetterTitle(
                    text: item.name.toUpperCase(),
                    style: _titleStyle(titleSize),
                    direction: _dir,
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: lip + 16,
                height: controls,
                child: _Controls(
                  item: item,
                  onAdd: _add,
                  onNext: () => _goTo(_target + 1),
                ),
              ),
              // The page's rounded edge, tucked over the hero.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: lip,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.c(AppColors.page),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(lip),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _arc() {
    final pos = _frame.pos;
    final f0 = pos.floor();
    final placed = <(double, Widget)>[];
    for (var j = f0 - 4; j <= f0 + 5; j++) {
      final k = j - pos;
      final a = math.min(k.abs(), 4.0);
      final op = 1 - ((k.abs() - 3.3) / 0.6).clamp(0.0, 1.0);
      if (op <= 0.01) continue;
      final s = k.sign;
      final i = math.min(3, a.floor());
      final f = a - i;
      double at(List<double> t) => ui.lerpDouble(t[i], t[i + 1], f)!;
      final bob = _still
          ? 0.0
          : math.sin(_frame.time / 4600 * 2 * math.pi + 1.37 * j);
      final size = at(_h) * 0.84 * _k;
      final x = _cx + s * at(_dx) * _k;
      final y = _cy + at(_dy) * _k - (0.5 * bob + 0.5) * 9 * _k;
      final rz = (s * at(_rz) + 0.4 * bob) * math.pi / 180;
      final ry = s * at(_ry) * math.pi / 180;
      final item = widget.items[_mod(j)];
      placed.add((
        a,
        Positioned(
          key: ValueKey(j),
          left: x - size / 2,
          top: y - size / 2,
          width: size,
          height: size,
          child: Opacity(
            opacity: op,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateZ(rz)
                ..rotateY(-ry),
              child: GestureDetector(
                onTap: j == _target ? _add : () => _goTo(j),
                child: Semantics(
                  container: true,
                  button: true,
                  label: j == _target ? 'Add ${item.name}' : item.name,
                  child: ProduceArt(item.produce),
                ),
              ),
            ),
          ),
        ),
      ));
    }
    // Furthest first, so the front pick is drawn on top.
    placed.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final p in placed) p.$2];
  }
}

/// The pick's colour, the new one spreading from the centre in a soft-edged
/// circle, under faint concentric rings.
class _Backdrop extends CustomPainter {
  _Backdrop(this.frame) : super(repaint: frame);

  final _Frame frame;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    canvas.drawRect(full, Paint()..color = frame.bgFrom);
    final c = frame.centre;
    if (frame.reveal < 1) {
      final far = [
        full.topLeft,
        full.topRight,
        full.bottomLeft,
        full.bottomRight,
      ].map((p) => (p - c).distance).reduce(math.max);
      final r = math.max(1.0, 1.45 * far * _glide.transform(frame.reveal));
      final soft = math.max(60.0, 0.35 * r).clamp(0.0, r);
      canvas.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            r,
            [frame.bgTo, frame.bgTo, frame.bgTo.withAlpha(0)],
            [0, (r - soft) / r, 1],
          ),
      );
    } else {
      canvas.drawRect(full, Paint()..color = frame.bgTo);
    }
    final maxR = size.height * 0.95;
    for (var r = 34.0; r < maxR; r += 40) {
      final a = 0.17 * math.pow(1 - r / maxR, 1.5);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20
          ..color = Color.fromRGBO(255, 255, 255, a.toDouble()),
      );
    }
  }

  @override
  bool shouldRepaint(_Backdrop old) => old.frame != frame;
}

/// Leaves drifting slowly around the edges.
class _Drift extends StatelessWidget {
  const _Drift({required this.frame, required this.still});

  final _Frame frame;
  final bool still;

  // x, y (fractions), size, base turn (degrees).
  static const _leaves = [
    (0.08, 0.30, 30.0, -18.0),
    (0.90, 0.44, 24.0, 160.0),
    (0.05, 0.66, 20.0, 40.0),
    (0.86, 0.70, 28.0, -60.0),
    (0.20, 0.16, 18.0, 100.0),
  ];

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, box) => AnimatedBuilder(
            animation: frame,
            builder: (context, _) => Stack(
              children: [
                for (var i = 0; i < _leaves.length; i++) _leaf(i, box),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _leaf(int i, BoxConstraints box) {
    final (x, y, size, turn) = _leaves[i];
    final t = still ? 0.0 : frame.time / (7000 + 900 * i) * 2 * math.pi;
    final g = i.isOdd ? -1 : 1;
    final dx = g * (12 + i % 3) * (0.5 - 0.5 * math.cos(t));
    final dy = -(22 + 3 * i) * (0.5 - 0.5 * math.cos(t));
    final angle = (turn + g * (14 + 4 * i) * math.sin(t)) * math.pi / 180;
    return Positioned(
      left: x * box.maxWidth - size / 2 + dx,
      top: y * box.maxHeight - size / 2 + dy,
      width: size,
      height: size,
      child: Transform.rotate(
        angle: angle,
        child: const Opacity(
          opacity: 0.55,
          child: LeafArt(color: Color(0x803D8C2E)),
        ),
      ),
    );
  }
}

/// "02" in big outlined figures.
class _Counter extends StatelessWidget {
  const _Counter({required this.index, required this.of});

  final int index;
  final int of;

  @override
  Widget build(BuildContext context) {
    final label = (index + 1).toString().padLeft(2, '0');
    return Semantics(
      label: 'Pick ${index + 1} of $of',
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 520),
        switchInCurve: const Cubic(0.22, 1, 0.36, 1),
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: Text(
          label,
          key: ValueKey(label),
          textScaler: TextScaler.noScaling,
          style: AppText.heroFigure.copyWith(
            fontSize: 76,
            letterSpacing: -2,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = const Color(0xE6FFFFFF),
          ),
        ),
      ),
    );
  }
}

class _AutoToggle extends StatelessWidget {
  const _AutoToggle({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      toggled: on,
      label: 'Autoplay',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: heroInk, width: 1.3),
                ),
                child: Icon(
                  on ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                  size: 11,
                  color: heroInk,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'AUTOPLAY',
                style: AppText.footnote.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: heroInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Price, the add button and the next button.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.item,
    required this.onAdd,
    required this.onNext,
  });

  final GroceryItem item;
  final VoidCallback onAdd;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(item.id),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      rupees(item.price),
                      style: AppText.figure.copyWith(
                        fontSize: 24,
                        color: heroInk,
                      ),
                    ),
                    if (item.was != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        rupees(item.was!),
                        style: AppText.footnote.copyWith(
                          color: heroInk.withAlpha(140),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${item.unit} · ${item.note}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: heroInk.withAlpha(190),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _Press(
          onTap: onAdd,
          child: Semantics(
            container: true,
            button: true,
            label: 'Add ${item.name} to basket',
            excludeSemantics: true,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: const BoxDecoration(
                color: heroInk,
                borderRadius: BorderRadius.all(Radius.circular(99)),
              ),
              alignment: Alignment.center,
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.bag_fill_badge_plus,
                    size: 17,
                    color: BrandColors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Add',
                    style: AppText.bodyStrong.copyWith(
                      fontSize: 15,
                      color: BrandColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _Press(
          onTap: onNext,
          child: Semantics(
            container: true,
            button: true,
            label: 'Next pick',
            excludeSemantics: true,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: BrandColors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1F1B2A12),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.arrow_right,
                size: 19,
                color: heroInk,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shrinks a touch while pressed.
class _Press extends StatefulWidget {
  const _Press({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.93 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Moves [child] down at [rate] of the scroll and fades it, so it lags
/// behind as the page scrolls up.
class _Parallax extends StatelessWidget {
  const _Parallax({
    required this.scroll,
    required this.height,
    required this.child,
    this.rate = 0.35,
  });

  final ValueListenable<double> scroll;
  final double height;
  final double rate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: scroll,
      child: child,
      builder: (context, offset, child) {
        final o = offset.clamp(0.0, height);
        return Opacity(
          opacity: (1 - o / (height * 0.85)).clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, o * rate), child: child),
        );
      },
    );
  }
}
