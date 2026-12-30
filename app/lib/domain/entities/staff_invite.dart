import 'package:equatable/equatable.dart';

/// The code with which a new staff member sets a password and signs in. The
/// server shows it once, so whoever receives this has to pass it on.
class StaffInvite extends Equatable {
  final String code;
  final DateTime expiresAt;

  const StaffInvite({required this.code, required this.expiresAt});

  factory StaffInvite.fromJson(Map<String, dynamic> json) => StaffInvite(
        code: json['code'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
      );

  @override
  List<Object?> get props => [code, expiresAt];
}
