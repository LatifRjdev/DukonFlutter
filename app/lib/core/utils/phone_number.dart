/// `+992XXXXXXXXX`, which is what the server takes, from a Tajik number typed
/// in any usual way. Null when [typed] is not one.
String? normalizePhone(String typed) {
  final digits = typed.replaceAll(RegExp(r'[\s()\-]'), '');
  final match = RegExp(r'^(?:\+|00)?(?:992)?(\d{9})$').firstMatch(digits);
  // "+927001122" has a plus and no country code.
  if (match == null || digits == '+${match[1]}') return null;
  return '+992${match[1]}';
}
