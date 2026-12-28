import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const initial = ProfileViewData(
    firstName: 'Juan',
    lastName: 'Dela Cruz',
    email: 'juan@example.com',
  );

  testWidgets('shows backend field errors on the matching form field', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfileScreen(
          initial: initial,
          onSubmit: (_) async {
            throw const ProfileSaveException(
              'Check the highlighted profile fields.',
              fieldErrors: {'phone': 'Phone must use the +63 format.'},
            );
          },
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location'),
      'Manila',
    );
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Phone must use the +63 format.'), findsOneWidget);
    expect(find.text('Check the highlighted profile fields.'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
  });
}
