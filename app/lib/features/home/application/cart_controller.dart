import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../queries/domain/vendor_query.dart';
import '../domain/grocery.dart';

/// One row of the basket: a single item, or a whole build-your-own box.
class CartLine {
  const CartLine({
    required this.key,
    required this.title,
    required this.detail,
    required this.price,
    required this.qty,
    required this.art,
    required this.tint,
  });

  final String key;
  final String title;
  final String detail;

  /// For one, in rupees.
  final int price;
  final int qty;
  final List<Produce> art;
  final Color tint;

  int get total => price * qty;

  CartLine withQty(int qty) => CartLine(
    key: key,
    title: title,
    detail: detail,
    price: price,
    qty: qty,
    art: art,
    tint: tint,
  );
}

class CartController extends Notifier<List<CartLine>> {
  @override
  List<CartLine> build() => const [];

  void addItem(GroceryItem item) => _add(
    CartLine(
      key: item.id,
      title: item.name,
      detail: item.unit,
      price: item.price,
      qty: 1,
      art: [item.produce],
      tint: item.tint,
    ),
  );

  /// A box of [picks] at their summed price less the box saving. The same
  /// picks in any order are the same box.
  void addBox(List<GroceryItem> picks) {
    final ids = [for (final p in picks) p.id]..sort();
    _add(
      CartLine(
        key: 'box:${ids.join('+')}',
        title: 'Your ${picks.length} box',
        detail: picks.map((p) => p.name).join(' · '),
        price: boxPrice(picks),
        qty: 1,
        art: [for (final p in picks) p.produce],
        tint: BrandColors.mint,
      ),
    );
  }

  void increment(String key) => _change(key, 1);

  /// Takes one off; the line goes at zero.
  void decrement(String key) => _change(key, -1);

  void _add(CartLine line) {
    final i = state.indexWhere((l) => l.key == line.key);
    if (i < 0) {
      state = [...state, line];
    } else {
      _change(line.key, 1);
    }
  }

  void _change(String key, int by) {
    state = [
      for (final l in state)
        if (l.key != key) l else if (l.qty + by > 0) l.withQty(l.qty + by),
    ];
  }
}

int boxPrice(List<GroceryItem> picks) =>
    picks.fold<int>(0, (sum, p) => sum + p.price) - Catalog.boxSaving;

extension CartTotals on List<CartLine> {
  int get count => fold(0, (sum, l) => sum + l.qty);
  int get total => fold(0, (sum, l) => sum + l.total);
  int qtyOf(String key) =>
      firstWhere((l) => l.key == key, orElse: () => _none).qty;
}

const _none = CartLine(
  key: '',
  title: '',
  detail: '',
  price: 0,
  qty: 0,
  art: [],
  tint: Color(0x00000000),
);

/// Emptied when Home goes away, i.e. on sign out.
final cartProvider =
    NotifierProvider.autoDispose<CartController, List<CartLine>>(
      CartController.new,
    );

extension CartLineQuery on CartLine {
  /// This line as a line of a WhatsApp query. A box's contents go in its
  /// name, since they don't fit as a pack size.
  QueryItem toQueryItem() {
    final fits = detail.length <= 20;
    final name = fits ? title : '$title ($detail)';
    return QueryItem(
      name: name.length > 80 ? '${name.substring(0, 79)}…' : name,
      quantity: qty,
      unit: fits ? detail : null,
    );
  }
}
