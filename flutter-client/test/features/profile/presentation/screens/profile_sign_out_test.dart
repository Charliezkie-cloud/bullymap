import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_token_store.dart';

void main() {
  late AppDatabase db;
  late ProfileRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  testWidgets('sign out removes the cached profile card', (tester) async {
    final session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    )..onSignedOut = repository.clearLocalAccountData;
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token-a',
        userId: 'user-a',
        expiresAt: DateTime.utc(2027),
      ),
    );
    await repository.saveProfile(
      const Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          title: 'Profile',
          repository: repository,
          placesRepository: UserPlacesRepository(db),
          authSession: session,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Juan Dela Cruz'), findsNothing);
    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('No profile yet'), findsOneWidget);
    expect(find.text('Set up profile'), findsOneWidget);
    expect(session.isSignedIn, isFalse);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.users).get(), isEmpty);
  });
}
