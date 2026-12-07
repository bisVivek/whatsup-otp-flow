import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/app_button.dart';
import '../../../ui/reveal.dart';
import '../../../ui/tab_entrance.dart';
import '../../queries/domain/vendor_query.dart';
import '../../queries/presentation/query_screen.dart';
import '../application/cart_controller.dart';
import '../domain/grocery.dart';
import 'widgets/produce_art.dart';
import 'widgets/shop_tab_bar.dart';

/// The basket tab: each line with its count, the total, and checkout. Lines
/// flow in each time the tab opens; empty, it sends you back to the shop.
class BasketScreen extends ConsumerWidget {
  const BasketScreen({super.key, required this.active, required this.onShop});

  final bool active;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartProvider);
    final cart = ref.read(cartProvider.notifier);
    final ink = context.c(AppColors.textPrimary);
    final muted = context.c(AppColors.textSecondary);
    final top = MediaQuery.paddingOf(context).top;
    final foot = ShopTabBar.clearance(context);

    return TabEntrance(
      active: active,
      builder: (context, enter) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.page,
              top + AppSpace.x6,
              AppSpace.page,
              AppSpace.x2,
            ),
            child: Reveal(
              animation: enter,
              end: 0.55,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      'Your basket',
                      style: AppText.largeTitle.copyWith(
                        fontSize: 34,
                        letterSpacing: -0.8,
                        color: ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lines.isEmpty
                        ? 'Delivered in 12 minutes, once you fill it.'
                        : '${lines.count} item${lines.count == 1 ? '' : 's'}'
                              ' · arriving in 12 minutes',
                    style: AppText.callout.copyWith(color: muted),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: lines.isEmpty
                ? _Empty(animation: enter, onShop: onShop, bottom: foot)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.page,
                      AppSpace.x2,
                      AppSpace.page,
                      AppSpace.x4,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, _) => Container(
                      height: 1,
                      color: context.c(AppColors.hairline),
                    ),
                    itemBuilder: (context, i) => Reveal(
                      animation: enter,
                      begin: (0.1 + 0.07 * i).clamp(0.0, 0.5),
                      end: (0.6 + 0.07 * i).clamp(0.0, 1.0),
                      child: _Line(
                        line: lines[i],
                        onMore: () => cart.increment(lines[i].key),
                        onLess: () => cart.decrement(lines[i].key),
                      ),
                    ),
                  ),
          ),
          if (lines.isNotEmpty)
            Reveal(
              animation: enter,
              begin: 0.3,
              end: 0.9,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.x3,
                  AppSpace.page,
                  foot + AppSpace.x2,
                ),
                decoration: BoxDecoration(
                  color: context.c(AppColors.card),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border(
                    top: BorderSide(color: context.c(AppColors.hairline)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Total',
                          style: AppText.bodyStrong.copyWith(color: ink),
                        ),
                        const Spacer(),
                        Text(
                          rupees(lines.total),
                          style: AppText.figure.copyWith(
                            fontSize: 24,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x3),
                    AppButton(
                      label: 'Checkout · ${rupees(lines.total)}',
                      onPressed: () => _checkout(context),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppButton.secondary(
                      label: 'Bulk WhatsApp query to vendors',
                      onPressed: () => QueryScreen.open(
                        context,
                        bulk: true,
                        items: [for (final l in lines) _queryItem(l)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A basket line as a query line. A box's contents go in its name, since
  /// they don't fit as a pack size.
  static QueryItem _queryItem(CartLine line) {
    final fits = line.detail.length <= 20;
    final name = fits ? line.title : '${line.title} (${line.detail})';
    return QueryItem(
      name: name.length > 80 ? '${name.substring(0, 79)}…' : name,
      quantity: line.qty,
      unit: fits ? line.detail : null,
    );
  }

  void _checkout(BuildContext context) => showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Checkout is next'),
      content: const Text(
        "Payments aren't connected yet. Your basket stays here until you "
        'sign out.',
      ),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.animation,
    required this.onShop,
    required this.bottom,
  });

  final Animation<double> animation;
  final VoidCallback onShop;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, bottom),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Reveal(
            animation: animation,
            begin: 0.1,
            end: 0.7,
            offset: 40,
            child: SizedBox(
              width: 180,
              height: 150,
              child: Stack(
                children: [
                  for (final (p, x, y, s) in const [
                    (Produce.bread, 0.0, 34.0, 92.0),
                    (Produce.milk, 92.0, 14.0, 84.0),
                    (Produce.avocado, 52.0, 66.0, 80.0),
                  ])
                    Positioned(
                      left: x,
                      top: y,
                      width: s,
                      height: s,
                      child: ProduceArt(p),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.x5),
          Reveal(
            animation: animation,
            begin: 0.25,
            end: 0.85,
            child: Column(
              children: [
                Text(
                  'Nothing in here yet',
                  style: AppText.title.copyWith(
                    color: context.c(AppColors.textPrimary),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap + on anything you like and it lands here.',
                  textAlign: TextAlign.center,
                  style: AppText.callout.copyWith(
                    color: context.c(AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: AppSpace.x5),
                AppButton(label: 'Start shopping', onPressed: onShop),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line, required this.onMore, required this.onLess});

  final CartLine line;
  final VoidCallback onMore;
  final VoidCallback onLess;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: line.tint,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(6),
            child: line.art.length == 1
                ? ProduceArt(line.art.single, shadow: false)
                : Stack(
                    children: [
                      for (var i = 0; i < line.art.length; i++)
                        Positioned(
                          left: i * 12.0,
                          top: i.isOdd ? 12 : 2,
                          width: 26,
                          height: 26,
                          child: ProduceArt(line.art[i], shadow: false),
                        ),
                    ],
                  ),
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.title,
                  style: AppText.bodyStrong.copyWith(
                    color: context.c(AppColors.textPrimary),
                  ),
                ),
                Text(
                  '${line.detail} · ${rupees(line.price)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: context.c(AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          _Step(icon: CupertinoIcons.minus, label: 'One less', onTap: onLess),
          SizedBox(
            width: 30,
            child: Text(
              '${line.qty}',
              textAlign: TextAlign.center,
              style: AppText.bodyStrong.copyWith(
                color: context.c(AppColors.textPrimary),
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
          _Step(icon: CupertinoIcons.add, label: 'One more', onTap: onMore),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(36, 44),
      onPressed: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.c(AppColors.tint),
        ),
        child: Icon(
          icon,
          size: 16,
          color: context.c(AppColors.accentInk),
          semanticLabel: label,
        ),
      ),
    );
  }
}
