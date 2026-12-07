import 'package:app_login/features/auth/presentation/widgets/rider_intro.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  /// The file's frames: rides on the spot until 28, then rides off.
  const ridesOffFrom = 28 / 94.99;

  Future<Animation<double>> showRider(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(400, 800),
            disableAnimations: reduceMotion,
          ),
          child: const RiderIntro(entrance: AlwaysStoppedAnimation(1)),
        ),
      ),
    );
    // Let the file load off the fake clock.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    return tester.widget<Lottie>(find.byType(Lottie)).controller!;
  }

  testWidgets(
    'rides in once, then keeps riding on the spot without riding off',
    (tester) async {
      final frame = await showRider(tester);

      final seen = <double>[];
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        seen.add(frame.value);
      }

      expect(seen.reduce((a, b) => a > b ? a : b), lessThan(ridesOffFrom));
      // Still moving after five seconds: it went back round, not to a stop.
      expect(tester.hasRunningAnimations, isTrue);
      expect(seen.skip(50).toSet().length, greaterThan(10));
    },
  );

  testWidgets('with reduced motion stands still', (tester) async {
    final frame = await showRider(tester, reduceMotion: true);
    final parked = frame.value;

    await tester.pump(const Duration(seconds: 2));

    expect(parked, greaterThan(0));
    expect(frame.value, parked);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
