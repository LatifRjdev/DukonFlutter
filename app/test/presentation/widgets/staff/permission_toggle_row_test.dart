import 'package:dukonpro/presentation/widgets/staff/permission_toggle_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/golden_pump_helper.dart';

void main() {
  Future<List<bool>> tapName(WidgetTester tester, {required bool enabled}) async {
    final changes = <bool>[];
    await pumpWidgetWithTheme(
      tester,
      PermissionToggleRow(
        permissionKey: 'view_reports',
        label: 'Отчёты',
        value: false,
        enabled: enabled,
        onChanged: changes.add,
      ),
      brightness: Brightness.light,
    );
    await tester.tap(find.text('Отчёты'));
    await tester.pumpAndSettle();
    return changes;
  }

  testWidgets('should switch when its name is tapped', (tester) async {
    expect(await tapName(tester, enabled: true), [true]);
  });

  testWidgets('should stay as it is when it cannot be changed',
      (tester) async {
    expect(await tapName(tester, enabled: false), isEmpty);
  });
}
