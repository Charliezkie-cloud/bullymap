import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/account_action.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_token_store.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('signed-out profile offers sign-in', (tester) async {
    final session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          title: 'Profile',
          repository: ProfileRepository(db.profileDao),
          placesRepository: UserPlacesRepository(db),
          authSession: session,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Set up profile'), findsOneWidget);
  });

  testWidgets('signed-out account actions call their callbacks', (tester) async {
    final session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    );
    var signedIn = 0;
    var signedUp = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileAccountAction(
            session: session,
            onSignIn: () => signedIn++,
            onSignUp: () => signedUp++,
            onSignOut: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(signedIn, 1);
    expect(signedUp, 0);

    await tester.tap(find.text('Sign up'));
    await tester.pump();
    expect(signedUp, 1);
  });

  testWidgets('sign-out updates the account action', (tester) async {
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token-a',
        userId: 'user-a',
        expiresAt: DateTime.utc(2027),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          title: 'Profile',
          repository: ProfileRepository(db.profileDao),
          placesRepository: UserPlacesRepository(db),
          authSession: session,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign out'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(session.isSignedIn, isFalse);
  });
}
