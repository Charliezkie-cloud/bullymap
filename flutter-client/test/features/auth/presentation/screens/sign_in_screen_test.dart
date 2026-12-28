import 'package:bullymap/features/auth/data/repositories/auth_repository.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_in_screen.dart';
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

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('requires an email and password', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        SignInScreen(
          onSignIn: ({required email, required password}) async {
            calls++;
          },
        ),
      ),
    );

    await _submit(tester);

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('shows repository errors without closing the form', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SignInScreen(
          onSignIn: ({required email, required password}) async {
            throw const AuthSignInException('Incorrect email or password.');
          },
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'wrong',
    );

    await _submit(tester);

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('returns true after a successful sign-in', (tester) async {
    bool? result;
    await tester.pumpWidget(
      _launcher(
        () => SignInScreen(
          onSignIn: ({required email, required password}) async {
            expect(email, 'juan@example.com');
            expect(password, 'secret');
          },
        ),
        onResult: (value) => result = value,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret',
    );
    await _submit(tester);

    expect(result, isTrue);
    expect(find.text('open'), findsOneWidget);
  });
}
