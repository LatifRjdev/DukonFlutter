import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_endpoints.dart';

/// Attaches the access token, and renews it when the server says it expired.
///
/// The only place that renews it. Each renewal replaces the token before it, so
/// after two at the same time the phone may keep the replaced one. The server
/// takes that for theft and signs the user out.
class ApiInterceptor extends Interceptor {
  final FlutterSecureStorage _storage;
  final VoidCallback? onSessionExpired;

  /// For the refresh and the repeated request. Has no interceptors, or a 401
  /// there would start all over again.
  final Dio _plainDio;

  Future<void>? _refreshing;

  ApiInterceptor({
    required FlutterSecureStorage storage,
    this.onSessionExpired,
    Dio? plainDio,
  })  : _storage = storage,
        _plainDio = plainDio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
            ));

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.read(key: 'access_token');
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final sent = options.headers['Authorization'];
    // Without a token this is a wrong password, not an expired session.
    if (err.response?.statusCode != 401 || sent == null) {
      return handler.next(err);
    }
    try {
      // Differs from `sent` when another request has renewed it meanwhile.
      if (sent == 'Bearer ${await _storage.read(key: 'access_token')}') {
        await (_refreshing ??=
            _refresh().whenComplete(() => _refreshing = null));
      }
      final token = await _storage.read(key: 'access_token');
      if (token == null) return handler.next(err);

      options.headers['Authorization'] = 'Bearer $token';
      final data = options.data;
      // A form can be sent only once.
      if (data is FormData) options.data = data.clone();
      handler.resolve(await _plainDio.fetch<dynamic>(options));
    } on DioException catch (e) {
      // What really went wrong, not the 401 that started it: that would read
      // as "signed out" where the answer was "no network" or "out of stock".
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }

  /// Ends the session only when the server refuses the token. A lost
  /// connection or a busy server says nothing about it, so those are thrown
  /// and the tokens stay.
  Future<void> _refresh() async {
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken == null) return _endSession();
    try {
      final response = await _plainDio.post<dynamic>(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.refresh}',
        data: {'refreshToken': refreshToken},
      );
      // The refresh token first: it is the one that keeps the session going if
      // the app is closed between the two writes.
      await _storage.write(
          key: 'refresh_token', value: response.data['refreshToken']);
      await _storage.write(
          key: 'access_token', value: response.data['accessToken']);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != 401 && status != 403) rethrow;
      // Another one is stored by now when the password was changed meanwhile:
      // that replaces the tokens without a refresh.
      if (await _storage.read(key: 'refresh_token') == refreshToken) {
        await _endSession();
      }
    }
  }

  Future<void> _endSession() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    onSessionExpired?.call();
  }
}
