import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/brand_mark.dart';

/// Wordmark and delivery time, floating over the page. Clear over the hero,
/// where it's always in light colours; once the hero has scrolled away it
/// takes the page colour, frosted.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, required this.scroll, required this.solidAfter});

  final ValueListenable<double> scroll;

  /// Scroll offset past which the bar gets its background.
  final double solidAfter;

  static const height = 56.0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return ValueListenableBuilder<double>(
      valueListenable: scroll,
      builder: (context, offset, _) {
        final solid = offset > solidAfter;
        final bar = Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.page, top, AppSpace.page, 0),
          child: SizedBox(
            height: HomeTopBar.height,
            child: Row(
              children: [
                const BrandMark(size: 24),
                const Spacer(),
                const _Eta(),
              ],
            ),
          ),
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: solid
              ? (CupertinoTheme.brightnessOf(context) == Brightness.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
              : SystemUiOverlayStyle.dark,
          child: ClipRect(
            child: BackdropFilter(
              enabled: solid,
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                decoration: BoxDecoration(
                  color: solid
                      ? context.c(AppColors.page).withAlpha(225)
                      : context.c(AppColors.page).withAlpha(0),
                  border: Border(
                    bottom: BorderSide(
                      color: solid
                          ? context.c(AppColors.hairline)
                          : const Color(0x00000000),
                    ),
                  ),
                ),
                // Over the pale hero the bar keeps its light-mode colours.
                child: solid
                    ? bar
                    : CupertinoTheme(
                        data: CupertinoTheme.of(context)
                            .copyWith(brightness: Brightness.light),
                        child: bar,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Eta extends StatelessWidget {
  const _Eta();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Delivery in 12 minutes',
      excludeSemantics: true,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.c(AppColors.card).withAlpha(210),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.bolt_fill,
              size: 14,
              color: context.c(AppColors.accentInk),
            ),
            const SizedBox(width: 4),
            Text(
              '12 min',
              style: AppText.label.copyWith(
                color: context.c(AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
