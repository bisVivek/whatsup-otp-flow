import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/cart_controller.dart';
import 'hero_carousel.dart' show heroInk;

enum ShopTab {
  shop('Shop', CupertinoIcons.house, CupertinoIcons.house_fill),
  basket('Basket', CupertinoIcons.bag, CupertinoIcons.bag_fill),
  profile('Profile', CupertinoIcons.person, CupertinoIcons.person_fill);

  const ShopTab(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// The floating bar at the bottom: a dark pill with a green one that slides,
/// with a little overshoot, to the tab you pick, where the icon fills and
/// its name opens out. Things you add fly to the basket icon, whose count
/// bounces as they land.
class ShopTabBar extends ConsumerStatefulWidget {
  const ShopTabBar({
    super.key,
    required this.current,
    required this.onSelected,
    required this.basketKey,
  });

  final ShopTab current;
  final ValueChanged<ShopTab> onSelected;

  /// On the basket icon: where added things fly to.
  final GlobalKey basketKey;

  static const height = 64.0;

  static double bottomGap(BuildContext context) =>
      math.max(MediaQuery.paddingOf(context).bottom, 12.0);

  /// How much of the screen's foot the bar covers, for scroll padding.
  static double clearance(BuildContext context) =>
      height + bottomGap(context) + 12;

  @override
  ConsumerState<ShopTabBar> createState() => _ShopTabBarState();
}

class _ShopTabBarState extends ConsumerState<ShopTabBar>
    with SingleTickerProviderStateMixin {
  late final _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  static final _bumpScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.3), weight: 35),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.3,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 65,
    ),
  ]);

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cartProvider.select((l) => l.count), (before, now) {
      if (now > (before ?? 0) && !MediaQuery.disableAnimationsOf(context)) {
        _bump.forward(from: 0);
      }
    });
    final count = ref.watch(cartProvider.select((l) => l.count));
    final still = MediaQuery.disableAnimationsOf(context);
    final slide = still ? Duration.zero : const Duration(milliseconds: 460);

    return Container(
      height: ShopTabBar.height,
      decoration: BoxDecoration(
        color: heroInk,
        borderRadius: BorderRadius.circular(ShopTabBar.height / 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, box) {
          final slot = box.maxWidth / ShopTab.values.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: slide,
                // Runs a touch past and settles back.
                curve: const Cubic(0.34, 1.4, 0.64, 1),
                left: slot * widget.current.index,
                top: 0,
                bottom: 0,
                width: slot,
                child: Container(
                  decoration: BoxDecoration(
                    color: BrandColors.green,
                    borderRadius: BorderRadius.circular(ShopTabBar.height),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final tab in ShopTab.values)
                    Expanded(
                      child: _Item(
                        tab: tab,
                        active: tab == widget.current,
                        count: tab == ShopTab.basket ? count : null,
                        iconKey: tab == ShopTab.basket
                            ? widget.basketKey
                            : null,
                        bump: tab == ShopTab.basket
                            ? _bump.drive(_bumpScale)
                            : null,
                        onTap: () {
                          if (tab != widget.current) {
                            HapticFeedback.selectionClick();
                          }
                          widget.onSelected(tab);
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.tab,
    required this.active,
    required this.onTap,
    this.count,
    this.iconKey,
    this.bump,
  });

  final ShopTab tab;
  final bool active;
  final VoidCallback onTap;
  final int? count;
  final Key? iconKey;
  final Animation<double>? bump;

  static const _cream = Color(0xFFF6F1E4);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final quick = still ? Duration.zero : const Duration(milliseconds: 300);
    final n = count ?? 0;
    final label = count == null
        ? tab.label
        : '${tab.label}, $n item${n == 1 ? '' : 's'}';

    Widget icon = AnimatedScale(
      scale: active ? 1.08 : 1,
      duration: quick,
      curve: Curves.easeOutBack,
      child: Icon(
        active ? tab.activeIcon : tab.icon,
        size: 22,
        color: active ? BrandColors.white : _cream.withAlpha(170),
      ),
    );
    if (count != null) {
      icon = SizedBox(
        key: iconKey,
        width: 28,
        height: 28,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            icon,
            Positioned(
              top: -6,
              right: -9,
              child: ScaleTransition(
                scale: bump ?? const AlwaysStoppedAnimation(1),
                child: AnimatedScale(
                  scale: n > 0 ? 1 : 0,
                  duration: quick,
                  curve: Curves.easeOutBack,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 19),
                    height: 19,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? BrandColors.white : BrandColors.mint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: active ? BrandColors.green : heroInk,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      '$n',
                      style: AppText.footnote.copyWith(
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: BrandColors.deepest,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            // The name opens out beside the icon of the chosen tab.
            Flexible(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: active ? 1 : 0),
                duration: quick,
                curve: AppMotion.curve,
                builder: (context, t, child) => ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: t,
                    child: Opacity(opacity: t, child: child),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(
                      color: BrandColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
