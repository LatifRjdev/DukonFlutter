import 'dart:io';

import 'package:dukonpro/domain/entities/shift.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bloc does not send out a state equal to the one it has. Whatever a class
/// leaves out of its comparison therefore stays old on the screen: the open
/// shift went on showing no sales however many there had been.
void main() {
  test('should tell two states of the same shift apart by their sales', () {
    ShiftModel shift({required int sales, required double total}) =>
        ShiftModel.fromJson({
          'id': 'shift-1',
          'storeId': 'store-1',
          'staffId': 'staff-1',
          'openedAt': '2026-12-29T19:20:06.663Z',
          'openingCash': 100,
          'salesCount': sales,
          'salesTotal': total,
          'status': 'OPEN',
        });

    expect(ShiftLoaded(currentShift: shift(sales: 0, total: 0)),
        isNot(ShiftLoaded(currentShift: shift(sales: 2, total: 39.5))));
    expect(shift(sales: 2, total: 39.5), shift(sales: 2, total: 39.5));
  });

  test('should compare every field of the data shown on screens', () {
    final files = [
      ...Directory('lib/domain/entities').listSync().whereType<File>(),
      ...Directory('lib/presentation/blocs')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('_state.dart')),
    ];
    final skipped = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final part in source.split(RegExp(r'^(?=(?:abstract |sealed |final )?class )', multiLine: true))) {
        final name = RegExp(r'class (\w+)').firstMatch(part)?[1];
        final props =
            RegExp(r'props\s*=>\s*(?:const\s*)?\[(.*?)\];', dotAll: true)
                .firstMatch(part)?[1];
        if (name == null || props == null) continue;
        for (final field
            in RegExp(r'^  final .+? (\w+);(\s*//.*)?$', multiLine: true)
                .allMatches(part)) {
          if (!RegExp('\\b${field[1]}\\b').hasMatch(props)) {
            skipped.add('$name.${field[1]}');
          }
        }
      }
    }
    expect(skipped, isEmpty);
  });
}
