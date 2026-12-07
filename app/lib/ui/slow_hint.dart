import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../core/theme/app_theme.dart';

/// Says the server is waking up once [waiting] has gone on for a few
/// seconds. On Render's free plan the API sleeps when nobody has used it for
/// a while, and the first request then takes up to a minute.
class SlowHint extends StatefulWidget {
  const SlowHint({
    super.key,
    required this.waiting,
    this.color,
    this.after = const Duration(seconds: 4),
  });

  final bool waiting;
  final Color? color;
  final Duration after;

  @override
  State<SlowHint> createState() => _SlowHintState();
}

class _SlowHintState extends State<SlowHint> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(SlowHint old) {
    super.didUpdateWidget(old);
    if (old.waiting != widget.waiting) _sync();
  }

  void _sync() {
    _timer?.cancel();
    _timer = null;
    if (widget.waiting) {
      _timer = Timer(widget.after, () {
        if (mounted) setState(() => _slow = true);
      });
    } else {
      _slow = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.c(AppColors.textSecondary);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: !_slow
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.x3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CupertinoActivityIndicator(radius: 7, color: color),
                    const SizedBox(width: AppSpace.x2),
                    Flexible(
                      child: Text(
                        'Waking up the server. The first try can take up '
                        'to a minute.',
                        textAlign: TextAlign.center,
                        style: AppText.footnote.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
