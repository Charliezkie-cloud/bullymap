import 'package:bullymap/core/network/token_store.dart';

class FakeTokenStore implements TokenStore {
  StoredSession? value;
  int clears = 0;
  bool failSave = false;

  @override
  Future<StoredSession?> read() async => value;

  @override
  Future<void> save(StoredSession session) async {
    if (failSave) throw StateError('secure storage unavailable');
    value = session;
  }

  @override
  Future<void> clear() async {
    clears++;
    value = null;
  }
}
