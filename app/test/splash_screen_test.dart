import 'package:app_login/core/router/splash_gate.dart';
import 'package:app_login/ui/splash_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> showSplash(WidgetTester tester) async {
    final container = ProviderContainer.test();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CupertinoApp(home: SplashScreen()),
      ),
    );
    return container;
  }

  testWidgets('opens the splash gate only after the sequence has played', (
    tester,
  ) async {
    final container = await showSplash(tester);

    await tester.pump(SplashScreen.length - const Duration(milliseconds: 100));
    expect(container.read(splashGateProvider), isFalse);
    expect(find.bySemanticsLabel('Erizo'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    expect(container.read(splashGateProvider), isTrue);
  });

  testWidgets('with reduced motion shows the still frame for the same time', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final container = await showSplash(tester);

    await tester.pump(SplashScreen.length - const Duration(milliseconds: 100));
    expect(container.read(splashGateProvider), isFalse);
    expect(find.bySemanticsLabel('Erizo'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    expect(container.read(splashGateProvider), isTrue);
  });
}
