import 'package:app_login/ui/slow_hint.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget hint({required bool waiting}) => CupertinoApp(
    home: Center(child: SlowHint(waiting: waiting)),
  );

  testWidgets('says the server is waking only once a wait drags on', (
    tester,
  ) async {
    final note = find.textContaining('Waking up the server');

    await tester.pumpWidget(hint(waiting: true));
    await tester.pump(const Duration(seconds: 3));
    expect(note, findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(note, findsOneWidget);

    // The answer came: it goes, and a quick next wait never shows it.
    await tester.pumpWidget(hint(waiting: false));
    await tester.pump(const Duration(milliseconds: 400));
    expect(note, findsNothing);
    await tester.pumpWidget(hint(waiting: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(hint(waiting: false));
    await tester.pump(const Duration(seconds: 5));
    expect(note, findsNothing);
  });
}
