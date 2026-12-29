import 'package:dukonpro/core/constants/app_constants.dart';
import 'package:dukonpro/presentation/widgets/common/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Flutter keeps a snackbar with an action until it is tapped. Ours floats
  // over the till's own buttons.
  testWidgets('should go away by itself when it has an action', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppSnackbar.withAction(
              context,
              message: 'Добавлен',
              actionLabel: 'В кассу',
              onAction: () {},
            ),
            child: const Text('Продать'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Продать'));
    await tester.pumpAndSettle();
    expect(find.text('Добавлен'), findsOneWidget);

    await tester.pump(AppConstants.snackbarDuration);
    await tester.pumpAndSettle();

    expect(find.text('Добавлен'), findsNothing);
  });
}
