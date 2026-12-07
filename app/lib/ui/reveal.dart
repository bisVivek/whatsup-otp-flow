import 'package:flutter/widgets.dart';

/// Fades [child] in and slides it up into place while [animation] runs
/// through [begin]…[end] (fractions of the whole animation). Give sibling
/// blocks staggered intervals to have a screen flow in piece by piece.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.animation,
    required this.child,
    this.begin = 0,
    this.end = 1,
    this.offset = 24,
  });

  final Animation<double> animation;
  final Widget child;
  final double begin;
  final double end;

  /// How far below its place it starts.
  final double offset;

  @override
  Widget build(BuildContext context) {
    final move = Interval(begin, end, curve: Curves.easeOutCubic);
    // Visible a little before it has finished moving, as in iOS.
    final fade = Interval(
      begin,
      begin + (end - begin) * 0.7,
      curve: Curves.easeOut,
    );
    return AnimatedBuilder(
      animation: animation,
      child: child,
      // Same structure at every value, so a text field inside keeps its
      // state when the animation ends.
      builder: (context, child) => Opacity(
        opacity: fade.transform(animation.value),
        child: Transform.translate(
          offset: Offset(0, (1 - move.transform(animation.value)) * offset),
          child: child,
        ),
      ),
    );
  }
}

/// Gives a screen an [entrance] animation (0 → 1) that plays once when the
/// screen first appears: after its page transition has finished, so the
/// effect is seen whole, or straight away when there is none. With the
/// system's reduce motion setting on, it jumps to the end.
mixin EntranceAnimation<T extends StatefulWidget>
    on SingleTickerProviderStateMixin<T> {
  Duration get entranceDuration => const Duration(milliseconds: 1200);

  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: entranceDuration,
  );

  /// The page's push transition, while we wait for it to finish.
  Animation<double>? _routeIn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!entrance.isDismissed || _routeIn != null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      entrance.value = 1;
      return;
    }
    final route = ModalRoute.of(context)?.animation;
    if (route == null || route.isCompleted) {
      entrance.forward();
    } else {
      _routeIn = route..addStatusListener(_onRouteStatus);
    }
  }

  void _onRouteStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    _routeIn?.removeStatusListener(_onRouteStatus);
    entrance.forward();
  }

  @override
  void dispose() {
    _routeIn?.removeStatusListener(_onRouteStatus);
    entrance.dispose();
    super.dispose();
  }
}
