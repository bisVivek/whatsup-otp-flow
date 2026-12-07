import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_theme.dart';
import 'basket_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'widgets/shop_tab_bar.dart';

/// The signed in app: shop, basket and profile under a floating tab bar.
/// Every tab stays alive, so the shop keeps its place and its carousel;
/// a tab out of sight has its clocks stopped.
class ShopShell extends StatefulWidget {
  const ShopShell({super.key});

  @override
  State<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends State<ShopShell> {
  final _basketKey = GlobalKey();
  ShopTab _tab = ShopTab.shop;

  void _select(ShopTab tab) {
    if (tab != _tab) setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final pages = {
      ShopTab.shop: HomeScreen(
        basketKey: _basketKey,
        onOpenBasket: () => _select(ShopTab.basket),
      ),
      ShopTab.basket: BasketScreen(
        active: _tab == ShopTab.basket,
        onShop: () => _select(ShopTab.shop),
      ),
      ShopTab.profile: ProfileScreen(
        active: _tab == ShopTab.profile,
        onOpenBasket: () => _select(ShopTab.basket),
      ),
    };

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          for (final MapEntry(key: tab, value: page) in pages.entries)
            _TabPage(active: tab == _tab, child: page),
          Positioned(
            left: AppSpace.page,
            right: AppSpace.page,
            bottom: ShopTabBar.bottomGap(context),
            child: ShopTabBar(
              current: _tab,
              onSelected: _select,
              basketKey: _basketKey,
            ),
          ),
        ],
      ),
    );
  }
}

/// One tab: fades and settles in when chosen, out when left. Out of sight
/// it takes no taps, says nothing to screen readers and runs no clocks.
class _TabPage extends StatelessWidget {
  const _TabPage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final duration = still ? Duration.zero : const Duration(milliseconds: 280);
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedScale(
              scale: active ? 1 : 0.985,
              duration: duration,
              curve: AppMotion.curve,
              // Inside the fades, so they still run as the tab goes.
              child: TickerMode(enabled: active, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
