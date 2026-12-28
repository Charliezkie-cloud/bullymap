import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/models/profile.dart';

class AuthLoginResult {
  const AuthLoginResult({required this.session, required this.profile});

  final StoredSession session;
  final Profile profile;
}
