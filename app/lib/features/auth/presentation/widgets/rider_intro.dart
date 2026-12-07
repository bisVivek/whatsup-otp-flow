import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/theme/app_theme.dart';

/// A delivery rider who scoots in from the right edge once, then keeps
/// riding on the spot. Decorative.
///
/// Starts once [entrance] has uncovered the lower screen. In the file the
/// rider rides in (frames 0–5), rides on the spot (5–28), then rides off to
/// the left (28–37). So the ride in plays once, up to [_loopEnd], and then
/// [_loopStart]–[_loopEnd] repeats; the rider never rides off. Its reds and
/// navy are swapped for the app's greens. With reduced motion it shows still.
class RiderIntro extends StatefulWidget {
  const RiderIntro({super.key, required this.entrance, this.size = 260});

  final Animation<double> entrance;
  final double size;

  @override
  State<RiderIntro> createState() => _RiderIntroState();
}

class _RiderIntroState extends State<RiderIntro> with TickerProviderStateMixin {
  /// Riding on the spot: the scooter is in the same place at both ends, so
  /// looping between them is seamless.
  static const _loopStart = 10.5;
  static const _loopEnd = 24.5;

  /// How far into the entrance the rider sets off.
  static const _startAt = 0.4;

  /// How long the rider takes to come in from the edge of the screen.
  static const _slideTime = Duration(milliseconds: 900);

  /// The file's colours, by ARGB, and the greens that replace them.
  static const _recolor = {
    0xFFCA2027: BrandColors.green,
    0xFFEF0000: Color(0xFF14A800),
    0xFF00437D: BrandColors.deepest,
  };

  /// The frame on show, as the composition's 0–1 progress.
  late final _frame = AnimationController(vsync: this);

  /// The ride in from the edge of the screen.
  late final _slide = AnimationController(vsync: this, duration: _slideTime);

  LottieComposition? _composition;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    widget.entrance.addListener(_maybeStart);
  }

  @override
  void dispose() {
    widget.entrance.removeListener(_maybeStart);
    _frame.dispose();
    _slide.dispose();
    super.dispose();
  }

  /// [frame] as the composition's 0–1 progress.
  double _at(double frame) {
    final c = _composition!;
    return ((frame - c.startFrame) / (c.endFrame - c.startFrame)).clamp(
      0.0,
      1.0,
    );
  }

  /// How long the file takes to play from frame [from] to [to].
  Duration _span(double from, double to) =>
      _composition!.duration * (_at(to) - _at(from));

  void _onLoaded(LottieComposition composition) {
    _composition = composition;
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _frame.value = _at(_loopStart);
      _slide.value = 1;
    } else {
      _maybeStart();
    }
  }

  void _maybeStart() {
    if (_composition == null || _started || widget.entrance.value < _startAt) {
      return;
    }
    _started = true;
    _slide.forward();
    // The ride in, once; then on the spot for good. The future only
    // completes if the ride in finishes, never after dispose.
    _frame
        .animateTo(_at(_loopEnd), duration: _span(0, _loopEnd))
        .then(
          (_) => _frame.repeat(
            min: _at(_loopStart),
            max: _at(_loopEnd),
            period: _span(_loopStart, _loopEnd),
          ),
        );
  }

  static Color _swap(Color color) => _recolor[color.toARGB32()] ?? color;

  @override
  Widget build(BuildContext context) {
    // The rider sits centred on the screen; it starts just past the right
    // edge.
    final travel = MediaQuery.sizeOf(context).width / 2 + widget.size / 2;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, child) {
          final arrive = Curves.easeOutCubic.transform(_slide.value);
          return Transform.translate(
            offset: Offset(travel * (1 - arrive), 0),
            child: child,
          );
        },
        child: Center(
          child: SizedBox.square(
            dimension: widget.size,
            child: Lottie.asset(
              'assets/login/venus.json',
              controller: _frame,
              onLoaded: _onLoaded,
              frameRate: FrameRate.max,
              delegates: LottieDelegates(
                values: [
                  ValueDelegate.color(const [
                    '**',
                  ], callback: (frame) => _swap(frame.startValue!)),
                  ValueDelegate.strokeColor(const [
                    '**',
                  ], callback: (frame) => _swap(frame.startValue!)),
                ],
              ),
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
