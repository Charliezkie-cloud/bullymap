import 'dart:async';

import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/auth/data/repositories/auth_repository.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_up_profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  bool launcher = false,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  if (!launcher) {
    await tester.pumpWidget(MaterialApp(home: home));
    return;
  }

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => home)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _enterNames(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'First name'),
    'Juan',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Last name'),
    'Dela Cruz',
  );
}

void main() {
  testWidgets('requires first and last name and shows the email read-only', (
    tester,
  ) async {
    var calls = 0;
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (_) async {
          calls++;
        },
      ),
    );

    expect(find.text('juan@example.com'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('juan@example.com'),
        matching: find.byType(InputDecorator),
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    expect(find.text('First name is required'), findsOneWidget);
    expect(find.text('Last name is required'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('submits the trimmed profile and its email', (tester) async {
    Profile? submitted;
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (profile) async {
          submitted = profile;
        },
      ),
      launcher: true,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      '  Juan  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Middle name'),
      ' Santos ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      ' Dela Cruz ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone'),
      ' +639171234567 ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location'),
      ' Cebu City ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(submitted?.firstName, 'Juan');
    expect(submitted?.middleName, 'Santos');
    expect(submitted?.lastName, 'Dela Cruz');
    expect(submitted?.phone, '+639171234567');
    expect(submitted?.location, 'Cebu City');
    expect(submitted?.email, 'juan@example.com');
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('shows server field errors and keeps the form open', (
    tester,
  ) async {
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (_) async => throw const AuthSignUpException(
          'Check your sign-up details and try again.',
          fieldErrors: {'firstName': 'First name is invalid.'},
        ),
      ),
    );
    await _enterNames(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('First name is invalid.'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('shows credential errors returned by the server', (tester) async {
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (_) async => throw const AuthSignUpException(
          'An account with this email already exists.',
          fieldErrors: {'email': 'An account with this email already exists.'},
        ),
      ),
    );
    await _enterNames(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('An account with this email already exists.'),
      findsWidgets,
    );
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('blocks duplicate submission while the request is running', (
    tester,
  ) async {
    final completion = Completer<void>();
    var calls = 0;
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (_) async {
          calls++;
          await completion.future;
        },
      ),
      launcher: true,
    );
    await _enterNames(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(calls, 1);

    completion.complete();
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('blocks leaving the profile step while submitting', (
    tester,
  ) async {
    final completion = Completer<void>();
    await _pump(
      tester,
      SignUpProfileScreen(
        email: 'juan@example.com',
        onSubmit: (_) => completion.future,
      ),
      launcher: true,
    );
    await _enterNames(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    await tester.pageBack();
    await tester.pump();
    expect(find.text('Set up your profile'), findsOneWidget);

    completion.complete();
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
}
