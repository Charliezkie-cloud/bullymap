import 'package:dio/dio.dart';

enum ApiFailureKind {
  offline,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  emailInUse,
  rateLimited,
  server,
  badResponse,
}

class ApiFailure implements Exception {
  const ApiFailure(this.kind, {this.fieldErrors = const {}});

  final ApiFailureKind kind;
  final Map<String, String> fieldErrors;

  factory ApiFailure.fromDioException(DioException error) {
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => const ApiFailure(
          ApiFailureKind.timeout,
        ),
        _ => const ApiFailure(ApiFailureKind.offline),
      };
    }

    final statusCode = response.statusCode;
    final data = _asMap(response.data);
    if (statusCode == null) {
      return const ApiFailure(ApiFailureKind.badResponse);
    }
    return switch (statusCode) {
      400 || 422 => ApiFailure(
        ApiFailureKind.validation,
        fieldErrors: _fieldErrors(data),
      ),
      401 => const ApiFailure(ApiFailureKind.unauthorized),
      403 => const ApiFailure(ApiFailureKind.forbidden),
      404 => const ApiFailure(ApiFailureKind.notFound),
      409 => _conflictFailure(data),
      429 => const ApiFailure(ApiFailureKind.rateLimited),
      >= 500 => const ApiFailure(ApiFailureKind.server),
      _ => const ApiFailure(ApiFailureKind.badResponse),
    };
  }

  static ApiFailure _conflictFailure(Map<String, dynamic>? data) {
    final title = data?['title'];
    if (title is String && title.toLowerCase().contains('email')) {
      return const ApiFailure(ApiFailureKind.emailInUse);
    }
    return const ApiFailure(ApiFailureKind.conflict);
  }

  static Map<String, String> _fieldErrors(Map<String, dynamic>? data) {
    final errors = data?['errors'];
    if (errors is! Map) return const {};

    final result = <String, String>{};
    for (final entry in errors.entries) {
      final key = entry.key;
      final messages = entry.value;
      if (key is! String || messages is! List || messages.isEmpty) continue;
      final message = messages.first;
      if (message is String && message.trim().isNotEmpty) {
        result[_camelCase(key)] = message;
      }
    }
    return Map.unmodifiable(result);
  }

  static String _camelCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toLowerCase() + value.substring(1);
  }

  static Map<String, dynamic>? _asMap(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }
}
