import 'package:flutter/cupertino.dart';

import '../core/theme/app_theme.dart';

/// The Erizo wordmark: the name in Bricolage Grotesque with a round dot.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 22, this.onDark = false});

  static const name = 'Erizo';

  final double size;

  /// Light colours, for the brand green: white with a mint dot.
  final bool onDark;

  /// The wordmark's type at [size], uncoloured: for screens that set the
  /// letters themselves (the splash animates them one by one).
  static TextStyle styleFor(double size) => TextStyle(
    fontFamily: kDisplayFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.04 * size,
    height: 1.1,
  );

  /// Diameter of the dot at [size].
  static double dotFor(double size) => size * 0.2;

  @override
  Widget build(BuildContext context) {
    final ink = onDark ? BrandColors.white : context.c(AppColors.textPrimary);
    final dot = onDark ? BrandColors.mint : context.c(AppColors.accent);
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            name,
            style: styleFor(size).copyWith(color: ink),
            textScaler: TextScaler.noScaling,
          ),
          SizedBox(width: size * 0.08),
          BrandDot(size: dotFor(size), color: dot, lift: size * 0.24),
        ],
      ),
    );
  }
}

/// The wordmark's dot, raised to sit on the text's baseline.
class BrandDot extends StatelessWidget {
  const BrandDot({
    super.key,
    required this.size,
    required this.color,
    required this.lift,
  });

  final double size;
  final Color color;
  final double lift;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: lift),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
