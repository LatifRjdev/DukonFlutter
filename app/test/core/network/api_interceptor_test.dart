import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dukonpro/core/network/api_interceptor.dart';

/// Stands in for the API, only stricter: `AuthService.refresh` also takes the
/// token before the current one, here each refresh token works once. Only the
/// newest access token is accepted.
class _FakeApi implements HttpClientAdapter {
  String access = 'fresh-0';
  String refresh = 'refresh-0';
  int refreshCalls = 0;
  int? refreshStatus;
  bool refreshOffline = false;
  Future<void> Function()? duringRefresh;
  int answer = 200;
  final bodies = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    final bytes = await requestStream?.expand((b) => b).toList() ?? <int>[];
    final body = utf8.decode(bytes, allowMalformed: true);
    // Long enough for every parallel request to be answered before the first
    // refresh is.
    await Future<void>.delayed(const Duration(milliseconds: 5));

    if (options.path.endsWith('/auth/refresh')) {
      refreshCalls++;
      await duringRefresh?.call();
      if (refreshOffline) {
        throw DioException.connectionError(
            requestOptions: options, reason: 'no route');
      }
      if (refreshStatus != null) return _json(refreshStatus!, {});
      if (jsonDecode(body)['refreshToken'] != refresh) return _json(401, {});
      access = 'fresh-$refreshCalls';
      refresh = 'refresh-$refreshCalls';
      return _json(200, {'accessToken': access, 'refreshToken': refresh});
    }
    if (options.headers['Authorization'] != 'Bearer $access') {
      if (options.path == '/slow') {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      return _json(401, {});
    }
    bodies.add(body);
    return _json(answer, {'ok': true});
  }

  ResponseBody _json(int status, Object body) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeApi api;
  late Dio dio;
  late int signedOut;
  const storage = FlutterSecureStorage();

  Future<void> signIn({String? access, String? refresh}) async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': ?access,
      'refresh_token': ?refresh,
    });
  }

  setUp(() async {
    api = _FakeApi();
    signedOut = 0;
    await signIn(access: 'expired', refresh: 'refresh-0');
    dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = api
      ..interceptors.add(ApiInterceptor(
        storage: storage,
        onSessionExpired: () => signedOut++,
        plainDio: Dio()..httpClientAdapter = api,
      ));
  });

  Future<DioException> failureOf(Future<Object?> request) async {
    try {
      await request;
    } on DioException catch (e) {
      return e;
    }
    fail('the request should have failed');
  }

  test('should refresh once when several requests meet an expired token',
      () async {
    final responses =
        await Future.wait([for (var i = 0; i < 4; i++) dio.get('/r$i')]);

    expect(responses.map((r) => r.statusCode), everyElement(200));
    expect(api.refreshCalls, 1);
    expect(signedOut, 0);
    expect(await storage.read(key: 'refresh_token'), 'refresh-1');
  });

  test('should reuse the new token when a 401 arrives after the refresh',
      () async {
    await Future.wait([dio.get('/fast'), dio.get('/slow')]);

    expect(api.refreshCalls, 1);
    expect(signedOut, 0);
  });

  test('should keep the session when the network drops during the refresh',
      () async {
    api.refreshOffline = true;

    final error = await failureOf(dio.get('/x'));

    expect(signedOut, 0);
    expect(await storage.read(key: 'refresh_token'), 'refresh-0');
    // Not a 401, or the data layer would read it as "signed out" instead of
    // falling back to what is stored on the phone.
    expect(error.response, isNull);
    expect(error.type, DioExceptionType.connectionError);
  });

  test('should keep the session when the server is too busy to refresh',
      () async {
    for (final status in [429, 500, 503]) {
      api.refreshStatus = status;
      final error = await failureOf(dio.get('/x'));
      expect(error.response?.statusCode, status);
    }

    expect(signedOut, 0);
    expect(await storage.read(key: 'refresh_token'), 'refresh-0');
  });

  test('should sign out once when the server refuses the refresh token',
      () async {
    api.refresh = 'revoked';

    final errors = await Future.wait(
        [for (var i = 0; i < 3; i++) failureOf(dio.get('/r$i'))]);

    expect(errors.map((e) => e.response?.statusCode), everyElement(401));
    expect(signedOut, 1);
    expect(await storage.read(key: 'access_token'), isNull);
    expect(await storage.read(key: 'refresh_token'), isNull);
  });

  test('should keep the new session when it arrives during a refused refresh',
      () async {
    // The password was changed: the old tokens are refused, and the reply with
    // the new ones is stored while the old refresh token is on its way.
    api
      ..access = 'after-change'
      ..refresh = 'refresh-after-change'
      ..duringRefresh = () async {
        await storage.write(
            key: 'refresh_token', value: 'refresh-after-change');
        await storage.write(key: 'access_token', value: 'after-change');
      };

    final response = await dio.get('/sync');

    expect(response.statusCode, 200);
    expect(signedOut, 0);
    expect(await storage.read(key: 'refresh_token'), 'refresh-after-change');
  });

  test('should not treat a 401 as an expired session when no token was sent',
      () async {
    await signIn();

    final error = await failureOf(dio.post('/auth/login'));

    expect(error.response?.statusCode, 401);
    expect(api.refreshCalls, 0);
    expect(signedOut, 0);
  });

  test('should report what the retry met when it fails for another reason',
      () async {
    api.answer = 409;

    final error = await failureOf(dio.post('/sales', data: {'a': 1}));

    expect(error.response?.statusCode, 409);
    expect(signedOut, 0);
  });

  test('should send an upload again when its token had expired', () async {
    final response = await dio.post('/upload',
        data: FormData.fromMap(
            {'file': MultipartFile.fromString('photo', filename: 'a.jpg')}));

    expect(response.statusCode, 200);
    expect(api.bodies.single, contains('photo'));
  });
}
