import 'package:flutter/widgets.dart';

/// Plays an animation (0 → 1) each time [active] turns on, for a tab whose
/// pieces should flow in every time it's opened (see `Reveal`). With reduce
/// motion it's simply at the end.
class TabEntrance extends StatefulWidget {
  const TabEntrance({
    super.key,
    required this.active,
    required this.builder,
    this.duration = const Duration(milliseconds: 900),
  });

  final bool active;
  final Duration duration;
  final Widget Function(BuildContext context, Animation<double> animation)
  builder;

  @override
  State<TabEntrance> createState() => _TabEntranceState();
}

class _TabEntranceState extends State<TabEntrance>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active && _ctrl.value == 0) _play();
  }

  @override
  void didUpdateWidget(TabEntrance old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _play();
  }

  void _play() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ctrl);
}
