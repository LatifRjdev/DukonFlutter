import '../entities/user.dart';

abstract class AuthRepository {
  Future<({User user, String accessToken, String refreshToken})> register({
    required String phone,
    required String password,
    required String name,
    String? email,
  });

  Future<({User user, String accessToken, String refreshToken})> login({
    required String phone,
    required String password,
  });

  /// First sign-in of a person whom a shop added as staff: [code] comes from
  /// the shop, [password] is the one they will use from now on.
  Future<({User user, String accessToken, String refreshToken})> acceptInvite({
    required String phone,
    required String code,
    required String password,
  });

  Future<void> logout();

  /// Destroys the account on the server and wipes what this device cached for
  /// it. Irreversible; required by Google Play for any app with sign-in.
  ///
  /// Unlike [logout], this clears the offline business data too: the server has
  /// deleted the stores and everything in them, so the cached copy is no longer
  /// a cache of anything.
  ///
  /// Throws before touching local state if the server refuses, so a failed
  /// attempt leaves the user signed in with their data intact. Distinguish the
  /// refusals by `ServerException.statusCode`: 403 means the password did not
  /// match, 400 that an owned store still has other active staff.
  Future<void> deleteAccount(String password);

  /// Signs out every other device; this one stays signed in.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<bool> isAuthenticated();

  Future<String?> getAccessToken();

  Future<User?> getCurrentUser();

  /// Round-trips to the backend (`GET /users/me`) to confirm the cached
  /// access token has not been revoked. Returns the fresh [User] on
  /// success and refreshes the local cache; throws if the server rejects
  /// the token (e.g. password changed elsewhere). Used by the app
  /// lifecycle observer to detect server-side token revocation when the
  /// app is brought back to the foreground.
  Future<User> verifyToken();

  Future<void> sendOtp(String phone);

  Future<({User user, String accessToken, String refreshToken})> verifyOtp(
    String phone,
    String code,
  );

  /// Returns the masked address when the code went by email, null when by SMS.
  /// Throws a `ServerException` with 422 when there is nowhere to send it.
  Future<String?> forgotPassword(String phone);

  /// Throws a `ServerException` with 400 when the code is wrong or has expired.
  /// The code stays valid for [resetPassword].
  Future<void> verifyResetCode(String phone, String code);

  Future<void> resetPassword(String phone, String code, String newPassword);

  /// Sends a code to [email]. [password] is the current one; the server answers
  /// 403 when it is wrong.
  Future<void> requestRecoveryEmail(String email, String password);

  /// Attaches the address the last code went to; 400 when the code is wrong.
  Future<void> confirmRecoveryEmail(String code);
}
