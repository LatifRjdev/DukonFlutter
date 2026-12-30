import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/network/dio_client.dart';
import '../../../domain/entities/user.dart';

abstract class AuthRemoteDatasource {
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

  Future<({User user, String accessToken, String refreshToken})> acceptInvite({
    required String phone,
    required String code,
    required String password,
  });

  Future<void> logout();

  /// `DELETE /users/me` — destroys the account, the stores this user owns and
  /// everything inside them. Irreversible, and required by Google Play for any
  /// app with sign-in.
  ///
  /// Throws [ServerException] with `statusCode` 403 when [password] does not
  /// match, and 400 when an owned store still has other active staff. The
  /// caller distinguishes the two by status: the exception's `message` is
  /// diagnostic-only and must not be shown (see exceptions.dart).
  Future<void> deleteAccount(String password);

  /// The tokens it returns replace the current ones, which stop working.
  Future<({String accessToken, String refreshToken})> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Hits `GET /users/me` against the backend with the current access token
  /// to confirm the session is still valid. Returns the up-to-date [User]
  /// payload on success; throws [UnauthorizedException] if the server says
  /// the token has been revoked (e.g. after a server-side password change
  /// bumped `tokensRevokedAt`).
  Future<User> verifyToken();

  Future<void> sendOtp(String phone);

  Future<({User user, String accessToken, String refreshToken})> verifyOtp(
    String phone,
    String code,
  );

  Future<String?> forgotPassword(String phone);

  Future<void> verifyResetCode(String phone, String code);

  Future<void> resetPassword(String phone, String code, String newPassword);

  /// Sends a code to [email]. [password] is the current one; the server answers
  /// 403 when it is wrong.
  Future<void> requestRecoveryEmail(String email, String password);

  /// Attaches the address the last code went to; 400 when the code is wrong.
  Future<void> confirmRecoveryEmail(String code);
}

class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final DioClient _dioClient;

  AuthRemoteDatasourceImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  @override
  Future<({User user, String accessToken, String refreshToken})> register({
    required String phone,
    required String password,
    required String name,
    String? email,
  }) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.register,
        data: {
          'phone': phone,
          'password': password,
          'name': name,
          'email': ?email,
        },
      );

      final data = response.data as Map<String, dynamic>;
      return (
        user: _mapUser(data['user'] as Map<String, dynamic>),
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<({User user, String accessToken, String refreshToken})> login({
    required String phone,
    required String password,
  }) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.login,
        data: {
          'phone': phone,
          'password': password,
        },
      );

      final data = response.data as Map<String, dynamic>;
      return (
        user: _mapUser(data['user'] as Map<String, dynamic>),
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<({User user, String accessToken, String refreshToken})> acceptInvite({
    required String phone,
    required String code,
    required String password,
  }) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.acceptInvite,
        data: {'phone': phone, 'code': code, 'password': password},
      );

      final data = response.data as Map<String, dynamic>;
      return (
        user: _mapUser(data['user'] as Map<String, dynamic>),
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dioClient.post(ApiEndpoints.logout);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> deleteAccount(String password) async {
    try {
      await _dioClient.delete(
        ApiEndpoints.userMe,
        data: {'password': password},
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<({String accessToken, String refreshToken})> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return (
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<User> verifyToken() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.userMe);
      return _mapUser(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> sendOtp(String phone) async {
    try {
      await _dioClient.post(
        ApiEndpoints.sendOtp,
        data: {'phone': phone},
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<({User user, String accessToken, String refreshToken})> verifyOtp(
    String phone,
    String code,
  ) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.verifyOtp,
        data: {'phone': phone, 'code': code},
      );

      final data = response.data as Map<String, dynamic>;
      return (
        user: _mapUser(data['user'] as Map<String, dynamic>),
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<String?> forgotPassword(String phone) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.forgotPassword,
        data: {'phone': phone},
      );
      final data = response.data;
      return data is Map && data['channel'] == 'email'
          ? data['sentTo'] as String?
          : null;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> verifyResetCode(String phone, String code) async {
    try {
      await _dioClient.post(
        ApiEndpoints.verifyResetCode,
        data: {'phone': phone, 'code': code},
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> resetPassword(
    String phone,
    String code,
    String newPassword,
  ) async {
    try {
      await _dioClient.post(
        ApiEndpoints.resetPassword,
        data: {
          'phone': phone,
          'code': code,
          'newPassword': newPassword,
        },
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> requestRecoveryEmail(String email, String password) async {
    try {
      await _dioClient.post(
        ApiEndpoints.recoveryEmail,
        data: {'email': email, 'password': password},
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  @override
  Future<void> confirmRecoveryEmail(String code) async {
    try {
      await _dioClient.post(
        ApiEndpoints.confirmRecoveryEmail,
        data: {'code': code},
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  User _mapUser(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      phone: json['phone'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      emailVerified: json['emailVerifiedAt'] != null,
      avatar: json['avatar'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String).toLocal()
          : DateTime.now(),
    );
  }

  Exception _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const NetworkException();
    }

    final statusCode = e.response?.statusCode;
    final rawMessage = (e.response?.data is Map) ? e.response?.data['message'] : null;
    final String message;
    if (rawMessage is List) {
      message = rawMessage.join(', ');
    } else if (rawMessage is String) {
      message = rawMessage;
    } else {
      message = e.message ?? 'Unknown error';
    }

    if (statusCode == 401) {
      return UnauthorizedException(message);
    }

    return ServerException(message, statusCode: statusCode);
  }
}
