import 'package:bullymap/core/auth/auth_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._session);

  static const skipAuthKey = 'bullymap.skipAuth';

  final AuthSession _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[skipAuthKey] == true) {
      handler.next(options);
      return;
    }

    final session = _session.currentSession;
    if (session != null) {
      options.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode == 401 && options.extra[skipAuthKey] != true) {
      final authorization = options.headers['Authorization'];
      if (authorization is String && authorization.startsWith('Bearer ')) {
        try {
          await _session.expireIfCurrent(authorization.substring(7));
        } catch (_) {
          debugPrint('Could not clear the expired auth session.');
        }
      }
    }
    handler.next(err);
  }
}
