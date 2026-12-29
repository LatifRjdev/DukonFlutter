/// What the server asks of a password at registration and when changing it
/// (`strong-password.validator.ts`; password_test.dart compares the two). The
/// app checks it too, because all the server answers is a 400.
const newPasswordMinLength = 8;

/// In lower case.
const commonPasswords = {
  '000000',
  '00000000',
  '12345678',
  '123456789',
  '1234567890',
  'password',
  'password1',
  'qwerty',
  'qwerty123',
  'qwertyuiop',
  'abc12345',
  'letmein',
  'welcome',
  'welcome1',
  'admin123',
  'iloveyou',
  'dokonpro',
  'tajikistan',
  'dushanbe',
};

bool isCommonPassword(String password) =>
    commonPasswords.contains(password.toLowerCase());
