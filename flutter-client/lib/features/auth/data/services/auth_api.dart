import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/core/network/auth_interceptor.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/profile_json.dart';
import 'package:bullymap/features/auth/data/models/auth_login_result.dart';
import 'package:dio/dio.dart';

class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<AuthLoginResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/login',
        data: {'email': email, 'password': password},
        options: Options(extra: {AuthInterceptor.skipAuthKey: true}),
      );
      return _parseAuthResponse(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<AuthLoginResult> register({
    required String password,
    required String confirmPassword,
    required Profile profile,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/register',
        data: {
          ...profileToUpdateJson(profile),
          'password': password,
          'confirmPassword': confirmPassword,
        },
        options: Options(extra: {AuthInterceptor.skipAuthKey: true}),
      );
      return _parseAuthResponse(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  AuthLoginResult _parseAuthResponse(Object? data) {
    final response = _asMap(data);
    final accessToken = response?['accessToken'];
    final expiresAt = response?['expiresAt'];
    final user = _asMap(response?['user']);
    final profile = _asMap(user?['profile']);
    if (accessToken is! String ||
        accessToken.isEmpty ||
        expiresAt is! String ||
        user == null ||
        profile == null) {
      throw const FormatException('Invalid auth response.');
    }

    final parsedExpiry = DateTime.tryParse(expiresAt);
    final userId = user['id'];
    final email = user['email'];
    if (parsedExpiry == null || userId is! String || email is! String) {
      throw const FormatException('Invalid auth response.');
    }

    return AuthLoginResult(
      session: StoredSession(
        accessToken: accessToken,
        userId: userId,
        expiresAt: parsedExpiry.toUtc(),
      ),
      profile: profileFromAuthJson(userId: userId, email: email, json: profile),
    );
  }

  Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}
