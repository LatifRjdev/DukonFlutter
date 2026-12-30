import 'dart:io';

import 'package:dukonpro/core/utils/password.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The server has the final say, but its refusal does not tell the app which
  // rule was broken. So the app has to know the same rules.
  final server = File(
    '../api/src/common/validators/strong-password.validator.ts',
  ).readAsStringSync();

  test('should know every password the server refuses as too common', () {
    final list = RegExp(r'COMMON_PASSWORDS = new Set<string>\(\[(.*?)\]\)',
            dotAll: true)
        .firstMatch(server)!
        .group(1)!;
    expect(
      commonPasswords,
      {for (final m in RegExp("'([^']+)'").allMatches(list)) m.group(1)},
    );
  });

  test('should ask for the length the server asks for', () {
    expect(server, contains('value.length < $newPasswordMinLength)'));
  });

  test('should recognise a common password in any case', () {
    expect(isCommonPassword('Password1'), isTrue);
    expect(isCommonPassword('moy-magazin'), isFalse);
  });
}
