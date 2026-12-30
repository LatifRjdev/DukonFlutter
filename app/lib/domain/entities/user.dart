import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String phone;
  final String name;
  final String? email;

  /// Whether password codes can go to [email]. Known only from `GET /users/me`:
  /// the sign-in answer and the cached user leave it false.
  final bool emailVerified;
  final String? avatar;
  final bool isActive;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.phone,
    required this.name,
    this.email,
    this.emailVerified = false,
    this.avatar,
    this.isActive = true,
    required this.createdAt,
  });

  User withAvatar(String? avatar) => User(
        id: id,
        phone: phone,
        name: name,
        email: email,
        emailVerified: emailVerified,
        avatar: avatar,
        isActive: isActive,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, phone, name, email, emailVerified, avatar, isActive, createdAt];
}
