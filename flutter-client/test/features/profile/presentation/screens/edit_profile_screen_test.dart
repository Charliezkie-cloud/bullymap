import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => MaterialApp(home: home);

Widget _launcher(Widget Function() screen) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => screen())),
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

FilledButton _saveButton(WidgetTester tester) {
  return tester.widget<FilledButton>(find.byType(FilledButton));
}

Future<void> _selectSuffix(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  const savedProfile = ProfileViewData(
    firstName: 'Juan',
    lastName: 'Dela Cruz',
    email: 'juan@example.com',
  );

  testWidgets('save is disabled until something changes', (tester) async {
    await _pump(
      tester,
      _app(EditProfileScreen(initial: savedProfile, onSubmit: (_) async {})),
    );

    expect(_saveButton(tester).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location'),
      'Cebu City',
    );
    await tester.pump();

    expect(_saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('dirty form asks before leaving and can discard', (tester) async {
    await _pump(
      tester,
      _launcher(
        () => EditProfileScreen(initial: savedProfile, onSubmit: (_) async {}),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan Miguel',
    );
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('clean form leaves without a prompt', (tester) async {
    await _pump(
      tester,
      _launcher(
        () => EditProfileScreen(initial: savedProfile, onSubmit: (_) async {}),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Discard changes?'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('required fields block the submit', (tester) async {
    ProfileViewData? submitted;
    await _pump(
      tester,
      _app(EditProfileScreen(onSubmit: (values) async => submitted = values)),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.pump();
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.text('Last name is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(submitted, isNull);
  });

  testWidgets('submit sends trimmed values and pops', (tester) async {
    ProfileViewData? submitted;
    await _pump(
      tester,
      _launcher(
        () => EditProfileScreen(onSubmit: (values) async => submitted = values),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      '  Juan  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      ' Dela Cruz ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      ' juan@example.com ',
    );
    await tester.pump();

    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(submitted?.displayName, 'Juan Dela Cruz');
    expect(submitted?.displayEmail, 'juan@example.com');
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('failed submit keeps the form and shows the message', (
    tester,
  ) async {
    await _pump(
      tester,
      _app(
        EditProfileScreen(
          onSubmit: (_) async => throw const ProfileSaveException(
            'That email is already used by another profile.',
          ),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await tester.pump();
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(
      find.text('That email is already used by another profile.'),
      findsOneWidget,
    );
    expect(find.text('Create profile'), findsOneWidget);
  });

  testWidgets('unexpected failure shows the fallback message', (tester) async {
    await _pump(
      tester,
      _app(
        EditProfileScreen(onSubmit: (_) async => throw Exception('disk full')),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await tester.pump();
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(find.text('Create profile'), findsOneWidget);
  });

  testWidgets('birth date opens a picker', (tester) async {
    await _pump(
      tester,
      _app(EditProfileScreen(initial: savedProfile, onSubmit: (_) async {})),
    );

    await tester.tap(find.widgetWithText(TextFormField, 'Birth date'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
  });

  testWidgets('clearing the birth date marks the form dirty', (tester) async {
    await _pump(
      tester,
      _app(
        EditProfileScreen(
          initial: ProfileViewData(
            firstName: 'Juan',
            lastName: 'Dela Cruz',
            email: 'juan@example.com',
            birthDate: DateTime(1990, 1, 5),
          ),
          onSubmit: (_) async {},
        ),
      ),
    );

    expect(find.text('Jan 5, 1990'), findsOneWidget);
    expect(_saveButton(tester).onPressed, isNull);

    await tester.tap(find.byTooltip('Clear birth date'));
    await tester.pump();

    expect(find.text('Jan 5, 1990'), findsNothing);
    expect(_saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('suffix dropdown lists None and the standard suffixes', (
    tester,
  ) async {
    await _pump(tester, _app(EditProfileScreen(onSubmit: (_) async {})));

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();

    for (final label in ['None', 'Jr.', 'Sr.', 'II', 'III', 'IV', 'V']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('suffix dropdown saves the selected suffix', (tester) async {
    ProfileViewData? submitted;
    await _pump(
      tester,
      _launcher(
        () => EditProfileScreen(onSubmit: (values) async => submitted = values),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await _selectSuffix(tester, 'Jr.');
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(submitted?.suffix, 'Jr.');
    expect(submitted?.displayName, 'Juan Dela Cruz Jr.');
  });

  testWidgets('None clears the saved suffix', (tester) async {
    ProfileViewData? submitted;
    const initial = ProfileViewData(
      firstName: 'Juan',
      lastName: 'Dela Cruz',
      email: 'juan@example.com',
      suffix: 'Jr.',
    );
    await _pump(
      tester,
      _launcher(
        () => EditProfileScreen(
          initial: initial,
          onSubmit: (values) async => submitted = values,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _selectSuffix(tester, 'None');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(submitted?.suffix, isNull);
    expect(submitted?.displayName, 'Juan Dela Cruz');
  });

  testWidgets('unknown saved suffix remains selectable', (tester) async {
    const initial = ProfileViewData(
      firstName: 'Juan',
      lastName: 'Dela Cruz',
      email: 'juan@example.com',
      suffix: 'Esq.',
    );
    await _pump(
      tester,
      _app(EditProfileScreen(initial: initial, onSubmit: (_) async {})),
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();

    expect(find.text('Esq.'), findsWidgets);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('V'), findsOneWidget);
  });

  testWidgets('suffix validator validates the selected value', (tester) async {
    ProfileViewData? submitted;
    await _pump(
      tester,
      _app(
        EditProfileScreen(
          validators: EditProfileValidators(
            suffix: (value) => value == 'V' ? 'V is not allowed' : null,
          ),
          onSubmit: (values) async => submitted = values,
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await _selectSuffix(tester, 'V');
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.text('V is not allowed'), findsOneWidget);
    expect(submitted, isNull);
  });
}
