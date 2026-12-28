import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/auth/data/services/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_http_client_adapter.dart';

void main() {
  final loginResponse = {
    'accessToken': 'token-a',
    'tokenType': 'Bearer',
    'expiresAt': '2027-01-01T00:00:00Z',
    'user': {
      'id': 'user-a',
      'email': 'juan@example.com',
      'role': 'Member',
      'profile': {
        'firstName': 'Juan',
        'middleName': null,
        'lastName': 'Dela Cruz',
        'suffix': null,
        'birthDate': '1990-01-05',
        'phone': '+639171234567',
        'location': 'Cebu City',
      },
    },
  };

  test('posts credentials and maps the login response', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async => jsonResponse(loginResponse),
    );
    final api = AuthApi(fakeDio(adapter));

    final result = await api.login(
      email: 'juan@example.com',
      password: 'secret',
    );

    expect(adapter.requests.single.path, '/api/auth/login');
    expect(adapter.requests.single.data, {
      'email': 'juan@example.com',
      'password': 'secret',
    });
    expect(result.session.accessToken, 'token-a');
    expect(result.session.userId, 'user-a');
    expect(result.session.expiresAt, DateTime.utc(2027));
    expect(result.profile.firstName, 'Juan');
    expect(result.profile.birthDate, DateTime(1990, 1, 5));
  });

  test('posts registration fields and maps the response', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async => jsonResponse(loginResponse, statusCode: 201),
    );
    final api = AuthApi(fakeDio(adapter));

    final result = await api.register(
      password: 'secret',
      confirmPassword: 'secret',
      profile: Profile(
        id: 'ignored-id',
        firstName: 'Juan',
        middleName: 'M.',
        lastName: 'Dela Cruz',
        suffix: 'Jr.',
        email: 'juan@example.com',
        phone: '+639171234567',
        birthDate: DateTime(1990, 1, 5),
        location: 'Cebu City',
      ),
    );

    expect(adapter.requests.single.path, '/api/auth/register');
    expect(adapter.requests.single.data, {
      'firstName': 'Juan',
      'middleName': 'M.',
      'lastName': 'Dela Cruz',
      'suffix': 'Jr.',
      'birthDate': '1990-01-05',
      'phone': '+639171234567',
      'location': 'Cebu City',
      'email': 'juan@example.com',
      'password': 'secret',
      'confirmPassword': 'secret',
    });
    expect(result.session.accessToken, 'token-a');
    expect(result.session.userId, 'user-a');
    expect(result.profile.firstName, 'Juan');
  });

  test('maps an invalid login response to a bad-response failure', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async => jsonResponse({'accessToken': 'token-a'}),
    );
    final api = AuthApi(fakeDio(adapter));

    await expectLater(
      api.login(email: 'juan@example.com', password: 'secret'),
      throwsA(
        isA<ApiFailure>().having(
          (failure) => failure.kind,
          'kind',
          ApiFailureKind.badResponse,
        ),
      ),
    );
  });

  test('maps a 401 to an unauthorized failure', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async =>
          jsonResponse({'title': 'Invalid credentials'}, statusCode: 401),
    );
    final api = AuthApi(fakeDio(adapter));

    await expectLater(
      api.login(email: 'juan@example.com', password: 'wrong'),
      throwsA(
        isA<ApiFailure>().having(
          (failure) => failure.kind,
          'kind',
          ApiFailureKind.unauthorized,
        ),
      ),
    );
  });
}
