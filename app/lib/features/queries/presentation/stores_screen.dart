import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../ui/app_button.dart';
import '../../../ui/grouped_section.dart';
import '../../home/application/cart_controller.dart';
import '../../home/domain/grocery.dart';
import '../../home/presentation/widgets/produce_art.dart';
import '../data/queries_repository.dart';
import '../domain/vendor_query.dart';
import 'query_screen.dart';

/// Every store, with the WhatsApp number its queries go to.
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(CupertinoPageRoute<void>(builder: (_) => const StoresScreen()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(vendorsProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Stores')),
      child: SafeArea(
        child: stores.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => Center(
            child: CupertinoButton(
              onPressed: () => ref.invalidate(vendorsProvider),
              child: Text(
                '${e is ApiException ? e.message : "Couldn't load stores"}\n'
                'Tap to try again',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (list) => ListView(
            padding: const EdgeInsets.all(AppSpace.page),
            children: [
              Text(
                'Tap a store to send it a query. It goes to the store on '
                'WhatsApp, and the store replies to you there.',
                style: AppText.callout.copyWith(
                  color: context.c(AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpace.x5),
              GroupedSection(
                children: [
                  for (final s in list)
                    GroupedRow(
                      leading: _Badge(s, size: 36),
                      title: s.name,
                      value: s.displayPhone,
                      showChevron: true,
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => StoreScreen(store: s),
                        ),
                      ),
                    ),
                ],
              ),
              if (list.length > 1) ...[
                const SizedBox(height: AppSpace.x6),
                AppButton.secondary(
                  label: 'Query all ${list.length} stores at once',
                  onPressed: () => QueryScreen.open(
                    context,
                    bulk: true,
                    items: [
                      for (final l in ref.read(cartProvider)) l.toQueryItem(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One store: who it is, its WhatsApp number, and what to ask it about.
class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key, required this.store});

  final Vendor store;

  void _ask(BuildContext context, List<QueryItem> items) =>
      QueryScreen.open(context, bulk: false, vendorId: store.id, items: items);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final basket = ref.watch(cartProvider);
    final ink = context.c(AppColors.textPrimary);
    final muted = context.c(AppColors.textSecondary);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(store.name)),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.page),
          children: [
            Semantics(
              container: true,
              child: Column(
                children: [
                  _Badge(store, size: 76),
                  const SizedBox(height: AppSpace.x3),
                  Text(
                    store.name,
                    textAlign: TextAlign.center,
                    style: AppText.title.copyWith(color: ink),
                  ),
                  if (store.area != null)
                    Text(
                      store.area!,
                      textAlign: TextAlign.center,
                      style: AppText.callout.copyWith(color: muted),
                    ),
                  if (store.displayPhone != null) ...[
                    const SizedBox(height: AppSpace.x2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          CupertinoIcons.chat_bubble_text_fill,
                          size: 16,
                          color: context.c(AppColors.accent),
                        ),
                        const SizedBox(width: AppSpace.x1),
                        Text(
                          'WhatsApp ${store.displayPhone}',
                          style: AppText.bodyStrong.copyWith(
                            color: context.c(AppColors.accentInk),
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.x6),
            AppButton(
              label: basket.isEmpty
                  ? 'Send query'
                  : 'Send my basket (${basket.count}) as a query',
              onPressed: () =>
                  _ask(context, [for (final l in basket) l.toQueryItem()]),
            ),
            const SizedBox(height: AppSpace.x6),
            GroupedSection(
              header: 'ASK ABOUT ONE ITEM',
              children: [
                for (final g in Catalog.all)
                  GroupedRow(
                    leading: SizedBox.square(
                      dimension: 30,
                      child: ProduceArt(g.produce),
                    ),
                    title: g.name,
                    value: g.unit,
                    showChevron: true,
                    onTap: () => _ask(context, [
                      QueryItem(name: g.name, quantity: 1, unit: g.unit),
                    ]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.store, {required this.size});

  final Vendor store;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: BrandColors.mint,
        shape: BoxShape.circle,
      ),
      child: Text(
        store.initials,
        style: AppText.bodyStrong.copyWith(
          fontSize: size * 0.36,
          color: BrandColors.deepest,
        ),
      ),
    ),
  );
}
