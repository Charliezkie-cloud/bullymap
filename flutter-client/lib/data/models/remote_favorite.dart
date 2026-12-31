import 'remote_place.dart';

class RemoteFavorite {
  const RemoteFavorite({
    required this.userPublicId,
    required this.place,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  final String userPublicId;
  final RemotePlace place;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}
