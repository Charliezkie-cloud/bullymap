import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/change_password_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_identity_card.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_token_store.dart';

class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository(AppDatabase db) : super(db.profileDao);

  Map<String, String>? changedPassword;

  @override
  Future<Profile?> getProfile() async {
    return const Profile(
      firstName: 'Juan',
      lastName: 'Dela Cruz',
      email: 'juan@example.com',
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    changedPassword = {
      'current': currentPassword,
      'new': newPassword,
      'confirmation': confirmPassword,
    };
  }
}

void main() {
  late AppDatabase db;
  late _FakeProfileRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = _FakeProfileRepository(db);
  });

  tearDown(() => db.close());

  Future<AuthSession> signedInSession() async {
    final session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    );
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token-a',
        userId: 'user-a',
        expiresAt: DateTime.utc(2027),
      ),
    );
    return session;
  }

  Future<void> pumpProfile(WidgetTester tester, AuthSession session) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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
  }

  testWidgets('signed-in profiles show the change password action', (
    tester,
  ) async {
    final session = await signedInSession();
    await pumpProfile(tester, session);

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ProfileIdentityCard),
        matching: find.text('Change password'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(find.text('Current password'), findsOneWidget);
    expect(find.text('New password'), findsOneWidget);
    expect(find.text('Confirm new password'), findsOneWidget);
  });

  testWidgets('signed-out profiles hide the change password action', (
    tester,
  ) async {
    final session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    );
    await pumpProfile(tester, session);

    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Change password'), findsNothing);
  });

  testWidgets(
    'a successful password change returns to Profile with a message',
    (tester) async {
      final session = await signedInSession();
      await pumpProfile(tester, session);

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Current password'),
        'old-password',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'New password'),
        'new-password',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'new-password',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();

      expect(repository.changedPassword, {
        'current': 'old-password',
        'new': 'new-password',
        'confirmation': 'new-password',
      });
      expect(find.byType(ChangePasswordScreen), findsNothing);
      expect(find.text('Password changed'), findsOneWidget);
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
    },
  );
}
