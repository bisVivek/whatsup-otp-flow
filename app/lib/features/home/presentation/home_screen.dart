import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/reveal.dart';
import '../../../ui/scroll_reveal.dart';
import '../application/cart_controller.dart';
import '../domain/grocery.dart';
import 'widgets/aisle_bar.dart';
import 'widgets/box_builder.dart';
import 'widgets/deal_card.dart';
import 'widgets/fly_to_cart.dart';
import 'widgets/hero_carousel.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/produce_art.dart';
import 'widgets/shop_tab_bar.dart';

/// The shop front: today's picks on a turning arc, search and aisles, the
/// deals, and a build-your-own box. Things you add fly into the basket.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.basketKey,
    required this.onOpenBasket,
  });

  /// The basket icon in the tab bar, where added things fly to.
  final GlobalKey basketKey;
  final VoidCallback onOpenBasket;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();
  final _offset = ValueNotifier<double>(0);
  Aisle _aisle = Aisle.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _offset.value = _scroll.offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  Future<void> _addItem(GroceryItem item, Rect from) async {
    await flyToCart(
      context,
      from: from,
      to: widget.basketKey,
      child: ProduceArt(item.produce),
    );
    if (mounted) ref.read(cartProvider.notifier).addItem(item);
  }

  Future<void> _addBox(List<GroceryItem> picks, List<Rect> from) async {
    await Future.wait([
      for (var i = 0; i < from.length && i < picks.length; i++)
        flyToCart(
          context,
          from: from[i],
          to: widget.basketKey,
          delay: Duration(milliseconds: 120 * i),
          child: ProduceArt(picks[i].produce),
        ),
    ]);
    if (mounted) ref.read(cartProvider.notifier).addBox(picks);
  }

  List<GroceryItem> get _deals {
    final q = _query.trim().toLowerCase();
    return [
      for (final item in Catalog.all)
        if ((_aisle == Aisle.all || item.aisle == _aisle) &&
            (q.isEmpty || item.name.toLowerCase().contains(q)))
          item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top + HomeTopBar.height;
    final heroHeight = (size.height * 0.8).clamp(560.0, 760.0);

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          // Reveals look again when the page changes size, as when it
          // arrives with the keyboard still up from signing in.
          ScrollRevealArea(
            child: CustomScrollView(
              controller: _scroll,
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _HeroGate(
                    scroll: _offset,
                    height: heroHeight,
                    child: HeroCarousel(
                      items: Catalog.picks,
                      height: heroHeight,
                      topInset: topInset,
                      scroll: _offset,
                      onAdd: _addItem,
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _searchAndAisles()),
                SliverToBoxAdapter(child: _dealsSection()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpace.x10),
                    child: BoxBuilder(onAddBox: _addBox),
                  ),
                ),
                SliverToBoxAdapter(child: _footer()),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: HomeTopBar(
              scroll: _offset,
              solidAfter: heroHeight - topInset - 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchAndAisles() {
    return ScrollReveal(
      builder: (context, reveal) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            animation: reveal,
            end: 0.6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                AppSpace.x2,
                AppSpace.page,
                AppSpace.x4,
              ),
              child: CupertinoSearchTextField(
                placeholder: 'Search avocados, milk, bread…',
                style: AppText.body.copyWith(
                  color: context.c(AppColors.textPrimary),
                ),
                placeholderStyle: AppText.body.copyWith(
                  color: context.c(AppColors.textMuted),
                ),
                backgroundColor: context.c(AppColors.card),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                onChanged: (q) => setState(() => _query = q),
              ),
            ),
          ),
          Reveal(
            animation: reveal,
            begin: 0.15,
            end: 0.75,
            child: AisleBar(
              selected: _aisle,
              onSelected: (a) => setState(() => _aisle = a),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dealsSection() {
    final deals = _deals;
    final cart = ref.watch(cartProvider);
    final heading = AppText.largeTitle.copyWith(
      fontSize: 40,
      height: 0.92,
      letterSpacing: -1.2,
      color: context.c(AppColors.textPrimary),
    );
    return ScrollReveal(
      builder: (context, reveal) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.x8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: LineRise(
                      animation: reveal,
                      style: heading,
                      lines: const ['GRAB', 'A DEAL'],
                    ),
                  ),
                  Reveal(
                    animation: reveal,
                    begin: 0.3,
                    end: 0.9,
                    child: Text(
                      'Fresh in today.\nGone by tonight.',
                      textAlign: TextAlign.right,
                      style: AppText.footnote.copyWith(
                        color: context.c(AppColors.textSecondary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.x4),
            SizedBox(
              height: DealCard.height + 30,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: AppMotion.curve,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.08, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: deals.isEmpty
                    ? Center(
                        key: const ValueKey('none'),
                        child: Text(
                          'Nothing matches "${_query.trim()}" here.',
                          style: AppText.callout.copyWith(
                            color: context.c(AppColors.textSecondary),
                          ),
                        ),
                      )
                    : ListView.separated(
                        key: ValueKey('${_aisle.name}|$_query'),
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.page,
                          4,
                          AppSpace.page,
                          26,
                        ),
                        itemCount: deals.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, i) => Reveal(
                          animation: reveal,
                          begin: (0.2 + 0.08 * i).clamp(0.0, 0.6),
                          end: (0.7 + 0.08 * i).clamp(0.0, 1.0),
                          offset: 40,
                          child: DealCard(
                            item: deals[i],
                            qty: cart.qtyOf(deals[i].id),
                            onAdd: (from) => _addItem(deals[i], from),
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

  Widget _footer() {
    return Container(
      color: BrandColors.deepest,
      padding: EdgeInsets.fromLTRB(
        AppSpace.page,
        0,
        AppSpace.page,
        AppSpace.x4 + ShopTabBar.clearance(context),
      ),
      child: Column(
        children: [
          Container(height: 1, color: const Color(0x26FFFFFF)),
          const SizedBox(height: AppSpace.x3),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Erizo · fresh in 12 minutes',
                  style: AppText.footnote.copyWith(
                    color: const Color(0xB3F6F1E4),
                  ),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                onPressed: widget.onOpenBasket,
                child: Text(
                  'View basket',
                  style: AppText.label.copyWith(color: BrandColors.mint),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stops the hero's frame clock while it's scrolled out of sight.
class _HeroGate extends StatefulWidget {
  const _HeroGate({
    required this.scroll,
    required this.height,
    required this.child,
  });

  final ValueListenable<double> scroll;
  final double height;
  final Widget child;

  @override
  State<_HeroGate> createState() => _HeroGateState();
}

class _HeroGateState extends State<_HeroGate> {
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    widget.scroll.addListener(_check);
  }

  @override
  void dispose() {
    widget.scroll.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final visible = widget.scroll.value < widget.height;
    if (visible != _visible) setState(() => _visible = visible);
  }

  @override
  Widget build(BuildContext context) =>
      TickerMode(enabled: _visible, child: widget.child);
}
