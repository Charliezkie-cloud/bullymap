import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home) => MaterialApp(home: home);

Widget _launcher(Widget Function() screen, {ValueChanged<bool?>? onResult}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            final result = await Navigator.of(context)
                .push<bool>(MaterialPageRoute(builder: (_) => screen()));
            onResult?.call(result);
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
}

Future<void> _enterCredentials(
  WidgetTester tester, {
  String email = 'juan@example.com',
  String password = 'secret123',
  String confirmation = 'secret123',
}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password'),
    password,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Confirm password'),
    confirmation,
  );
}

void main() {
  testWidgets('requires email, password, and confirmation before continuing', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        SignUpScreen(
          onSignUp:
              ({
                required password,
                required confirmPassword,
                required profile,
              }) async {
                calls++;
              },
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.text('Confirm your password'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('rejects a mismatched password confirmation', (tester) async {
    await tester.pumpWidget(
      _app(
        SignUpScreen(
          onSignUp: ({
            required password,
            required confirmPassword,
            required profile,
          }) async {},
        ),
      ),
    );
    await _enterCredentials(tester, confirmation: 'different123');

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('completes both steps and returns true to the launcher', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    bool? result;
    String? submittedPassword;
    String? submittedConfirmation;
    Profile? submittedProfile;
    await tester.pumpWidget(
      _launcher(
        () => SignUpScreen(
          onSignUp:
              ({
                required password,
                required confirmPassword,
                required profile,
              }) async {
                submittedPassword = password;
                submittedConfirmation = confirmPassword;
                submittedProfile = profile;
              },
        ),
        onResult: (value) => result = value,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _enterCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Set up your profile'), findsOneWidget);
    expect(submittedProfile, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(submittedPassword, 'secret123');
    expect(submittedConfirmation, 'secret123');
    expect(submittedProfile?.firstName, 'Juan');
    expect(submittedProfile?.lastName, 'Dela Cruz');
    expect(submittedProfile?.email, 'juan@example.com');
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('back from the profile step preserves the credentials', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SignUpScreen(
          onSignUp: ({
            required password,
            required confirmPassword,
            required profile,
          }) async {},
        ),
      ),
    );
    await _enterCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.widgetWithText(TextFormField, 'Email'))
          .controller
          ?.text,
      'juan@example.com',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Confirm password'),
          )
          .controller
          ?.text,
      'secret123',
    );
  });
}
