import 'package:app_login/core/storage/token_storage.dart';
import 'package:app_login/features/auth/data/auth_repository.dart';
import 'package:app_login/features/home/application/cart_controller.dart';
import 'package:app_login/features/home/domain/grocery.dart';
import 'package:app_login/features/home/presentation/basket_screen.dart';
import 'package:app_login/features/home/presentation/home_screen.dart';
import 'package:app_login/features/home/presentation/shop_shell.dart';
import 'package:app_login/features/home/presentation/widgets/aisle_bar.dart';
import 'package:app_login/features/home/presentation/widgets/deal_card.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  group('cart', () {
    test('adds, counts and totals; a line goes at zero', () {
      final container = ProviderContainer.test();
      final cart = container.read(cartProvider.notifier);

      cart.addItem(Catalog.avocado);
      cart.addItem(Catalog.avocado);
      cart.addItem(Catalog.milk);
      var lines = container.read(cartProvider);
      expect(lines.count, 3);
      expect(lines.qtyOf('avocado'), 2);
      expect(lines.total, 2 * 149 + 72);

      cart.decrement('milk');
      lines = container.read(cartProvider);
      expect(lines.qtyOf('milk'), 0);
      expect(lines, hasLength(1));
    });

    test('a box costs its picks less the saving, whatever the order', () {
      final container = ProviderContainer.test();
      final cart = container.read(cartProvider.notifier);

      cart.addBox(const [Catalog.mango, Catalog.lemon, Catalog.avocado]);
      cart.addBox(const [Catalog.avocado, Catalog.mango, Catalog.lemon]);
      final lines = container.read(cartProvider);
      expect(lines, hasLength(1));
      expect(lines.single.qty, 2);
      expect(lines.single.price, 349 + 39 + 149 - Catalog.boxSaving);
    });

    test('rupees groups thousands', () {
      expect(rupees(99), '₹99');
      expect(rupees(1249), '₹1,249');
      expect(rupees(125000), '₹125,000');
    });
  });

  group('home', () {
    // The page scrolls down; the aisles and the deals scroll across.
    final page = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    final deals = find
        .descendant(
          of: find.byKey(const ValueKey('all|')),
          matching: find.byType(Scrollable),
        )
        .first;
    final aisles = find
        .descendant(
          of: find.byType(AisleBar),
          matching: find.byType(Scrollable),
        )
        .first;

    Future<void> scrollTo(
      WidgetTester tester,
      Finder scrollable,
      double offset,
    ) async {
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(offset.clamp(0, position.maxScrollExtent));
      await tester.pumpAndSettle();
    }

    Future<void> showHome(WidgetTester tester, {double keyboard = 0}) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      // Still: no entrance, bob, drift, autoplay or flights.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(
              MemoryTokenStorage()..token = '1|token',
            ),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          ],
          child: const CupertinoApp(home: ShopShell()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('arriving with the keyboard up, the shop shows once it goes', (
      tester,
    ) async {
      // Straight from typing the code, as after signing in.
      await showHome(tester, keyboard: 1000);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      // Still faded out, the aisles would say nothing to a screen reader.
      expect(find.bySemanticsLabel('Fruits'), findsOneWidget);
    });

    testWidgets('next turns the carousel to the following pick', (
      tester,
    ) async {
      await showHome(tester);
      expect(find.bySemanticsLabel('HASS AVOCADO'), findsOneWidget);
      expect(find.bySemanticsLabel('Pick 1 of 7'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Next pick'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('ALPHONSO MANGO'), findsOneWidget);
      expect(find.bySemanticsLabel('Pick 2 of 7'), findsOneWidget);
    });

    testWidgets('adding from the hero and a deal card fills the basket', (
      tester,
    ) async {
      await showHome(tester);

      await tester.tap(
        find.bySemanticsLabel('Add Hass avocado to basket').first,
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Basket, 1 item'), findsOneWidget);

      // Bring the deals up mid-screen, then slide across to the milk.
      await scrollTo(tester, page, 700);
      await scrollTo(tester, deals, 4 * (DealCard.width + 14));
      await tester.pumpAndSettle();
      final milk = find.bySemanticsLabel('Add Farm milk to basket');
      await tester.tap(milk);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Basket, 2 items'), findsOneWidget);
    });

    testWidgets('an aisle shows only its own deals', (tester) async {
      await showHome(tester);

      await scrollTo(tester, page, 400);
      await scrollTo(tester, aisles, double.infinity);
      await tester.tap(find.text('Bakery'));
      await tester.pumpAndSettle();

      expect(find.text('Sourdough loaf'), findsOneWidget);
      expect(find.text('Hass avocado'), findsNothing);
    });

    testWidgets('the box fills itself, then goes in the basket as one', (
      tester,
    ) async {
      await showHome(tester);

      final button = find.bySemanticsLabel('Add box to basket');
      await tester.scrollUntilVisible(button, 300, scrollable: page);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      // Clears just after; says so for a moment, then asks again.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Added to basket'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.bySemanticsLabel('Pick 3 more'), findsOneWidget);

      final element = tester.element(find.byType(HomeScreen));
      final lines = ProviderScope.containerOf(element).read(cartProvider);
      expect(lines, hasLength(1));
      expect(lines.single.key, startsWith('box:'));
    });

    testWidgets('the tab bar opens the basket and the profile', (
      tester,
    ) async {
      await showHome(tester);
      expect(find.bySemanticsLabel('Basket, 0 items'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Basket, 0 items'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing in here yet'), findsOneWidget);

      // Back to the shop, add, and the basket has it with its total.
      await tester.tap(find.bySemanticsLabel('Start shopping'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Add Hass avocado to basket'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Basket, 1 item'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BasketScreen),
          matching: find.text('Hass avocado'),
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Checkout · ₹149'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Deepak Kumar'), findsWidgets);
      expect(find.text('deepak.kumar@gmail.com'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    });
  });
}
