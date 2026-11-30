import 'package:bullymap/features/home/data/services/search_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late int tokenCount;

  SearchSession createSession() =>
      SearchSession(now: () => now, newToken: () => 'token-${++tokenCount}');

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
    tokenCount = 0;
  });

  test('reuses one token across suggests within the idle timeout', () {
    final session = createSession();

    final first = session.tokenForSuggest();
    now = now.add(const Duration(seconds: 60));

    expect(session.tokenForSuggest(), first);
  });

  test('rotates the token after a retrieve', () {
    final session = createSession();

    final first = session.tokenForSuggest();
    session.markRetrieved();

    expect(session.tokenForSuggest(), isNot(first));
  });

  test('starts a new session after 50 suggests', () {
    final session = createSession();

    final first = session.tokenForSuggest();
    for (var i = 0; i < 49; i++) {
      session.tokenForSuggest();
    }

    expect(session.tokenForSuggest(), isNot(first));
  });

  test('starts a new session after 170 seconds without a suggest', () {
    final session = createSession();

    final first = session.tokenForSuggest();
    now = now.add(const Duration(seconds: 170));

    expect(session.tokenForSuggest(), isNot(first));
  });

  test('startIfStale keeps an active session but replaces a retrieved one', () {
    final session = createSession();

    final first = session.tokenForSuggest();
    session.startIfStale();
    expect(session.token, first);

    session.markRetrieved();
    session.startIfStale();
    expect(session.token, isNot(first));
  });
}
