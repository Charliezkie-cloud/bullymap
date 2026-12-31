import 'remote_place.dart';

class RemoteHistory {
  const RemoteHistory({
    required this.userPublicId,
    required this.place,
    required this.firstViewedAt,
    required this.lastViewedAt,
    required this.viewCount,
    required this.updatedAt,
    required this.deletedAt,
  });

  final String userPublicId;
  final RemotePlace place;
  final DateTime firstViewedAt;
  final DateTime lastViewedAt;
  final int viewCount;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}
