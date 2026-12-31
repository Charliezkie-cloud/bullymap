import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/models/remote_favorite.dart';
import 'package:bullymap/data/models/remote_history.dart';
import 'package:bullymap/data/models/remote_place.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:dio/dio.dart';

class UserPlacesApi {
  UserPlacesApi(this._dio);

  final Dio _dio;

  Future<List<RemoteFavorite>> fetchFavorites() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/favorites',
        queryParameters: const {'includeDeleted': true},
      );
      return _parseList(response.data, _parseFavorite);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<List<RemoteHistory>> fetchHistory() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/history',
        queryParameters: const {'includeDeleted': true},
      );
      return _parseList(response.data, _parseHistory);
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<RemoteFavorite> saveFavorite(UserPlaceSyncTarget target) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/favorites',
        data: _targetJson(target),
      );
      return _parseFavorite(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  Future<void> removeFavorite({
    required String userPublicId,
    required UserPlaceSyncTarget target,
  }) async {
    try {
      await _dio.delete<Object?>(_itemPath('favorites', userPublicId, target));
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    }
  }

  Future<void> removeHistory({
    required String userPublicId,
    required UserPlaceSyncTarget target,
  }) async {
    try {
      await _dio.delete<Object?>(_itemPath('history', userPublicId, target));
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    }
  }

  Future<RemoteHistory> recordHistory(UserPlaceSyncTarget target) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/history',
        data: _targetJson(target),
      );
      return _parseHistory(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiFailure.fromDioException(error);
    } on FormatException {
      throw const ApiFailure(ApiFailureKind.badResponse);
    }
  }

  String _itemPath(
    String collection,
    String userPublicId,
    UserPlaceSyncTarget target,
  ) {
    final user = Uri.encodeComponent(userPublicId);
    if (target.placePublicId != null) {
      return '/api/$collection/$user/'
          '${Uri.encodeComponent(target.placePublicId!)}';
    }
    return '/api/$collection/$user/mapbox/'
        '${Uri.encodeComponent(target.mapboxId!)}';
  }

  Map<String, Object?> _targetJson(UserPlaceSyncTarget target) {
    if (target.placePublicId != null) {
      return {'placePublicId': target.placePublicId};
    }
    return {
      'mapboxId': target.mapboxId,
      'placeName': target.placeName,
      if (target.placeAddress != null) 'placeAddress': target.placeAddress,
      'placeLatitude': target.latitude,
      'placeLongitude': target.longitude,
    };
  }

  List<T> _parseList<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    if (data is! List) throw const FormatException('Expected a list.');
    return data.map((item) => parse(_asMap(item))).toList();
  }

  RemoteFavorite _parseFavorite(Map<String, dynamic> json) {
    return RemoteFavorite(
      userPublicId: _requiredString(json['userPublicId']),
      place: _parsePlace(json),
      createdAt: _requiredDate(json['createdAt']),
      updatedAt: _requiredDate(json['updatedAt']),
      deletedAt: _optionalDate(json['deletedAt']),
    );
  }

  RemoteHistory _parseHistory(Map<String, dynamic> json) {
    return RemoteHistory(
      userPublicId: _requiredString(json['userPublicId']),
      place: _parsePlace(json),
      firstViewedAt: _requiredDate(json['firstViewedAt']),
      lastViewedAt: _requiredDate(json['lastViewedAt']),
      viewCount: _requiredInt(json['viewCount']),
      updatedAt: _requiredDate(json['updatedAt']),
      deletedAt: _optionalDate(json['deletedAt']),
    );
  }

  RemotePlace _parsePlace(Map<String, dynamic> json) {
    return RemotePlace(
      placePublicId: _optionalString(json['placePublicId']),
      mapboxId: _optionalString(json['mapboxId']),
      placeName: _requiredString(json['placeName']),
      placeAddress: _optionalString(json['placeAddress']),
      placeLatitude: _requiredDouble(json['placeLatitude']),
      placeLongitude: _requiredDouble(json['placeLongitude']),
      placePhone: _optionalString(json['placePhone']),
      placeEmail: _optionalString(json['placeEmail']),
      categoryCode: _optionalString(json['categoryCode']),
      ownerUserId: _optionalString(json['ownerUserId']),
    );
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Expected an object.');
  }

  String _requiredString(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      throw const FormatException('Missing or invalid string.');
    }
    return value;
  }

  String? _optionalString(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      throw const FormatException('Invalid string.');
    }
    return value.trim().isEmpty ? null : value;
  }

  DateTime _requiredDate(Object? value) {
    final date = _optionalDate(value);
    if (date == null) throw const FormatException('Missing or invalid date.');
    return date;
  }

  DateTime? _optionalDate(Object? value) {
    if (value == null) return null;
    if (value is! String) throw const FormatException('Invalid date.');
    final date = DateTime.tryParse(value);
    if (date == null) throw const FormatException('Invalid date.');
    return date.toUtc();
  }

  double _requiredDouble(Object? value) {
    if (value is! num) {
      throw const FormatException('Missing or invalid number.');
    }
    return value.toDouble();
  }

  int _requiredInt(Object? value) {
    if (value is! num) {
      throw const FormatException('Missing or invalid number.');
    }
    return value.toInt();
  }
}
