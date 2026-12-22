import 'package:uuid/uuid.dart';

// Mapbox bills Search Box usage per session, and every completed session is
// billable, including one abandoned when a new token is used. These rules
// rotate the token only when the current session has actually ended.
class SearchSession {
  // Constants
  static const maxSuggestsPerSession = 50;
  static const idleTimeout = Duration(seconds: 170);

  // States
  final DateTime Function() _now;
  final String Function() _newToken;
  late String _token;
  int _suggestCount = 0;
  DateTime? _lastSuggestAt;
  bool _needsNewSession = false;

  SearchSession({DateTime Function()? now, String Function()? newToken})
    : _now = now ?? DateTime.now,
      _newToken = newToken ?? _uuidToken {
    _token = _newToken();
  }

  // Getters
  String get token => _token;

  // Methods
  String tokenForSuggest() {
    if (_needsNewSession ||
        _isIdle() ||
        _suggestCount >= maxSuggestsPerSession) {
      _rotate();
    }

    _suggestCount++;
    _lastSuggestAt = _now();
    return _token;
  }

  void markRetrieved() => _needsNewSession = true;

  void startIfStale() {
    if (_needsNewSession || _isIdle()) _rotate();
  }

  bool _isIdle() {
    final lastSuggestAt = _lastSuggestAt;
    return lastSuggestAt != null &&
        _now().difference(lastSuggestAt) >= idleTimeout;
  }

  void _rotate() {
    _token = _newToken();
    _suggestCount = 0;
    _lastSuggestAt = null;
    _needsNewSession = false;
  }

  static String _uuidToken() => const Uuid().v4();
}
