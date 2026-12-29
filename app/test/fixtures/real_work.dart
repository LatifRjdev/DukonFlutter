import 'package:flutter_test/flutter_test.dart';

/// Lets work that takes real time, like reading or writing a file, finish
/// after a tap: a widget test's own clock never does it.
Future<void> waitFor(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'nothing came of it');
}
