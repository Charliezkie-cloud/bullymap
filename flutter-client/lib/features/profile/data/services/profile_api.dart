import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/profile_json.dart';
import 'package:dio/dio.dart';

class ProfileApi {
  ProfileApi(this._dio);

  final Dio _dio;

  Future<Profile> fetchProfile(String userId) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/profiles/${Uri.encodeComponent(userId)}',
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<Profile> updateProfile(String userId, Profile profile) async {
    try {
      final response = await _dio.put<Object?>(
        '/api/profiles/${Uri.encodeComponent(userId)}',
        data: profileToUpdateJson(profile),
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<void> changePassword(
    String userId, {
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      await _dio.put<Object?>(
        '/api/profiles/${Uri.encodeComponent(userId)}/password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
        },
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    }
  }

  Profile _parseProfile(Object? data) {
    if (data is! Map<String, dynamic>) {
      if (data is Map) {
        return profileFromApiJson(Map<String, dynamic>.from(data));
      }
      throw const FormatException('Invalid profile response.');
    }
    return profileFromApiJson(data);
  }
}
