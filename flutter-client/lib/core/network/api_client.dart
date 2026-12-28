import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/config/env.dart';
import 'package:bullymap/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';

class ApiClient {
  ApiClient._() : dio = _createDio();

  static final ApiClient instance = ApiClient._();

  static const connectTimeout = Duration(seconds: 10);
  static const sendTimeout = Duration(seconds: 30);
  static const receiveTimeout = Duration(seconds: 20);

  final Dio dio;

  static Dio _createDio() {
    final baseUrl = Env.apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        sendTimeout: sendTimeout,
        receiveTimeout: receiveTimeout,
        followRedirects: false,
        headers: const {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(AuthInterceptor(AuthSession.instance));
    return dio;
  }
}
