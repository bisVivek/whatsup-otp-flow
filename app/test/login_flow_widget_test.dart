import 'package:app_login/app.dart';
import 'package:app_login/core/storage/token_storage.dart';
import 'package:app_login/features/auth/data/auth_repository.dart';
import 'package:app_login/features/home/presentation/home_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('WhatsApp number, code, then the shop', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The login rider and the home carousel move forever, so nothing would
    // settle; with reduced motion they stand still.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);

    // A bad number stays on the screen with an error.
    await tester.enterText(find.byType(CupertinoTextField), '12345');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid WhatsApp number'), findsOneWidget);

    await tester.enterText(find.byType(CupertinoTextField), '+91 99999 99999');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(find.text('Check WhatsApp'), findsOneWidget);

    // A wrong code shows the error and how many tries are left.
    await tester.enterText(find.byType(CupertinoTextField), '111111');
    await tester.pumpAndSettle();
    expect(find.textContaining('4 tries left'), findsOneWidget);
    // The cleared field keeps focus so the next try needs no extra tap.
    final otpInput = tester.widget<EditableText>(find.byType(EditableText));
    expect(otpInput.controller.text, isEmpty);
    expect(otpInput.focusNode.hasFocus, isTrue);

    await tester.enterText(find.byType(CupertinoTextField), '123456');
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.bySemanticsLabel('HASS AVOCADO'), findsOneWidget);
    expect(find.bySemanticsLabel('Basket, 0 items'), findsOneWidget);

    // Sign out from the profile tab, after a confirm, lands on sign in.
    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });
}
