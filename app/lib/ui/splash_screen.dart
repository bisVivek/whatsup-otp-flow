import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';

import '../core/router/splash_gate.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/application/auth_controller.dart';
import 'brand_mark.dart';
import 'slow_hint.dart';

/// The launch splash, after the waged.io one. One timeline:
///
/// 1. the screen opens as two [BrandColors.deep] halves (the Android launch
///    window's colour, so there is no flash) that split apart to reveal
///    [BrandColors.green];
/// 2. a person strolls in with a coffee, past trees and flowers (a looping
///    Lottie in the brand greens), and keeps walking;
/// 3. "Erizo" rises letter by letter from behind a clean edge, then its
///    mint dot pops;
/// 4. everything eases out and [splashGateProvider] opens. The router also
///    waits for the stored session check before moving on.
///
/// With reduced motion the finished screen shows still, for the same time.
/// The colours are fixed: the splash looks the same in light and dark mode.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// How long the splash plays.
  static const length = Duration(milliseconds: 3800);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _timeline =
      AnimationController(
          vsync: this,
          duration: SplashScreen.length,
          // Flutter runs normal animations at 5% speed when the system disables
          // animations; this one is also the hold time, so it keeps its length.
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addStatusListener((status) {
          if (status.isCompleted && mounted) {
            ref.read(splashGateProvider.notifier).finish();
          }
        })
        ..forward();

  /// [from]–[to] in milliseconds of the timeline, as a curved 0–1.
  Animation<double> _phase(
    int from,
    int to, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    final ms = SplashScreen.length.inMilliseconds;
    return CurvedAnimation(
      parent: _timeline,
      curve: Interval(
        math.min(from / ms, 1),
        math.min(to / ms, 1),
        curve: curve,
      ),
    );
  }

  late final _split = _phase(60, 620, Curves.easeInOutCubic);
  late final _walker = _phase(280, 900);
  late final _letters = [
    for (var i = 0; i < BrandMark.name.length; i++)
      _phase(480 + i * 45, 480 + i * 45 + 380),
  ];
  late final _dot = _phase(820, 1180, Curves.easeOutBack);
  late final _exit = _phase(
    SplashScreen.length.inMilliseconds - 420,
    SplashScreen.length.inMilliseconds,
    Curves.easeIn,
  );

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    double v(Animation<double> a) => still ? 1 : a.value;
    final auth = ref.watch(authControllerProvider);
    final restoring = auth.isLoading && !auth.hasValue;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: BrandColors.green,
        child: AnimatedBuilder(
          animation: _timeline,
          builder: (context, _) {
            final split = v(_split);
            final exit = still ? 0.0 : _exit.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                // The halves slide apart: top up, bottom down.
                if (split < 1) ...[
                  _Half(top: true, open: split),
                  _Half(top: false, open: split),
                ],
                Center(
                  child: Opacity(
                    opacity: 1 - exit,
                    child: Transform.scale(
                      scale: 1 + 0.06 * exit,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: v(_walker),
                            child: Transform.translate(
                              offset: Offset(0, 24 * (1 - v(_walker))),
                              child: _Walker(animate: !still),
                            ),
                          ),
                          _Wordmark(
                            letters: [for (final l in _letters) v(l)],
                            dot: v(_dot),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Past the animation and still checking the saved session:
                // the server is most likely waking up.
                Positioned(
                  left: AppSpace.page,
                  right: AppSpace.page,
                  bottom: MediaQuery.paddingOf(context).bottom + AppSpace.x8,
                  child: SlowHint(
                    waiting: restoring,
                    color: const Color(0xE6FFFFFF),
                    after: const Duration(seconds: 6),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The strolling scene, edge to edge. The file is square with empty sky on
/// top, so it is cropped to the band from the treetops to the ground. Still
/// (first frame) with reduced motion; nothing, at the same size, if it
/// cannot load.
class _Walker extends StatelessWidget {
  const _Walker({required this.animate});

  final bool animate;

  /// Height of the band as a share of the width.
  static const _aspect = 0.735;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return SizedBox(
      width: screen.width,
      // Never more than about half the screen, e.g. on a tablet.
      height: math.min(screen.width * _aspect, screen.height * 0.48),
      child: Lottie.asset(
        'assets/splash/walking-outside.json',
        animate: animate,
        frameRate: FrameRate.max,
        fit: BoxFit.cover,
        alignment: const Alignment(0, 0.1),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// One half of the screen in the darker green, sliding off its edge as
/// [open] goes 0 → 1.
class _Half extends StatelessWidget {
  const _Half({required this.top, required this.open});

  final bool top;
  final double open;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
      heightFactor: 0.5,
      child: FractionalTranslation(
        translation: Offset(0, top ? -open : open),
        child: const ColoredBox(color: BrandColors.deep),
      ),
    );
  }
}

/// "Erizo" in white, each letter rising into place from behind the
/// baseline as its progress in [letters] goes 0 → 1, then the mint dot
/// popping as [dot] does.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.letters, required this.dot});

  final List<double> letters;
  final double dot;

  static const _size = 46.0;

  @override
  Widget build(BuildContext context) {
    final style = BrandMark.styleFor(_size).copyWith(color: BrandColors.white);
    return Semantics(
      label: BrandMark.name,
      excludeSemantics: true,
      // Clipped, so each letter comes up from behind an invisible edge.
      child: ClipRect(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _size * 0.3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < BrandMark.name.length; i++)
                Opacity(
                  opacity: letters[i].clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, _size * 1.2 * (1 - letters[i])),
                    child: Text(
                      BrandMark.name[i],
                      style: style,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              const SizedBox(width: _size * 0.08),
              Transform.scale(
                scale: dot,
                child: BrandDot(
                  size: BrandMark.dotFor(_size),
                  color: BrandColors.mint,
                  lift: _size * 0.24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
