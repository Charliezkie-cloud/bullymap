import 'package:bullymap/features/profile/presentation/screens/change_password_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home) => MaterialApp(home: home);

Widget _launcher(Widget Function() screen) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context)
              .push<bool>(MaterialPageRoute<bool>(builder: (_) => screen())),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(widget);
}

Future<void> _fill(
  WidgetTester tester, {
  required String current,
  required String next,
  required String confirmation,
}) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Current password'),
    current,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'New password'),
    next,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Confirm new password'),
    confirmation,
  );
  await tester.pump();
}

Finder _submitButton() => find.widgetWithText(FilledButton, 'Change password');

void main() {
  testWidgets('requires all three password fields', (tester) async {
    var submitted = false;
    await _pump(
      tester,
      _app(
        ChangePasswordScreen(
          onSubmit:
              ({
                required String currentPassword,
                required String newPassword,
                required String confirmPassword,
              }) async {
                submitted = true;
              },
        ),
      ),
    );

    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(find.text('Current password is required'), findsOneWidget);
    expect(find.text('New password is required'), findsOneWidget);
    expect(find.text('Confirm your new password'), findsOneWidget);
    expect(submitted, isFalse);
  });

  testWidgets('validates the new password and its confirmation', (
    tester,
  ) async {
    await _pump(
      tester,
      _app(
        ChangePasswordScreen(
          onSubmit: ({
            required String currentPassword,
            required String newPassword,
            required String confirmPassword,
          }) async {},
        ),
      ),
    );

    await _fill(
      tester,
      current: 'old-password',
      next: 'short',
      confirmation: 'short',
    );
    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(find.text('Password must be at least 8 characters'), findsOneWidget);

    await _fill(
      tester,
      current: 'old-password',
      next: 'new-password',
      confirmation: 'different-password',
    );
    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('submits the raw passwords and pops with success', (
    tester,
  ) async {
    Map<String, String>? submitted;
    await _pump(
      tester,
      _launcher(
        () => ChangePasswordScreen(
          onSubmit:
              ({
                required String currentPassword,
                required String newPassword,
                required String confirmPassword,
              }) async {
                submitted = {
                  'current': currentPassword,
                  'new': newPassword,
                  'confirmation': confirmPassword,
                };
              },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _fill(
      tester,
      current: ' old password ',
      next: ' new password ',
      confirmation: ' new password ',
    );
    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(submitted, {
      'current': ' old password ',
      'new': ' new password ',
      'confirmation': ' new password ',
    });
    expect(find.text('open'), findsOneWidget);
    expect(find.byType(ChangePasswordScreen), findsNothing);
  });

  testWidgets('shows server errors on the matching field', (tester) async {
    await _pump(
      tester,
      _app(
        ChangePasswordScreen(
          onSubmit:
              ({
                required String currentPassword,
                required String newPassword,
                required String confirmPassword,
              }) async {
                throw const ChangePasswordException(
                  'Check the highlighted password fields.',
                  fieldErrors: {
                    'currentPassword': 'Current password is incorrect.',
                  },
                );
              },
        ),
      ),
    );

    await _fill(
      tester,
      current: 'wrong-password',
      next: 'new-password',
      confirmation: 'new-password',
    );
    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(find.text('Current password is incorrect.'), findsOneWidget);
    expect(find.text('Check the highlighted password fields.'), findsOneWidget);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('unexpected failure shows the fallback message', (tester) async {
    await _pump(
      tester,
      _app(
        ChangePasswordScreen(
          onSubmit: ({
            required String currentPassword,
            required String newPassword,
            required String confirmPassword,
          }) async => throw Exception('network down'),
        ),
      ),
    );

    await _fill(
      tester,
      current: 'old-password',
      next: 'new-password',
      confirmation: 'new-password',
    );
    await tester.tap(_submitButton());
    await tester.pumpAndSettle();

    expect(
      find.textContaining("Couldn't change your password"),
      findsOneWidget,
    );
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('each password field can be revealed and hidden', (tester) async {
    await _pump(
      tester,
      _app(
        ChangePasswordScreen(
          onSubmit: ({
            required String currentPassword,
            required String newPassword,
            required String confirmPassword,
          }) async {},
        ),
      ),
    );

    expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(3));

    await tester.tap(find.byTooltip('Show password').first);
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });
}
