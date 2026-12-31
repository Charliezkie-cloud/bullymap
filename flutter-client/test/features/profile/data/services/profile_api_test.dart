import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/features/profile/data/services/profile_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_http_client_adapter.dart';

void main() {
  test('puts the password payload on the profile password endpoint', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async => ResponseBody.fromString(
        '',
        204,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    final api = ProfileApi(fakeDio(adapter));

    await api.changePassword(
      'user-a',
      currentPassword: 'old-password',
      newPassword: 'new-password',
      confirmPassword: 'new-password',
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/profiles/user-a/password');
    expect(request.data, {
      'currentPassword': 'old-password',
      'newPassword': 'new-password',
      'confirmPassword': 'new-password',
    });
  });

  test('maps validation errors to their password fields', () async {
    final adapter = FakeHttpClientAdapter(
      (_) async => jsonResponse({
        'title': 'One or more validation errors occurred.',
        'errors': {
          'currentPassword': ['Current password is incorrect.'],
        },
      }, statusCode: 400),
    );
    final api = ProfileApi(fakeDio(adapter));

    await expectLater(
      api.changePassword(
        'user-a',
        currentPassword: 'wrong-password',
        newPassword: 'new-password',
        confirmPassword: 'new-password',
      ),
      throwsA(
        isA<ApiFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              ApiFailureKind.validation,
            )
            .having(
              (failure) => failure.fieldErrors['currentPassword'],
              'currentPassword error',
              'Current password is incorrect.',
            ),
      ),
    );
  });
}
