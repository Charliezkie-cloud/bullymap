import 'package:bullymap/core/auth/auth_session.dart';
import 'package:material_ui/material_ui.dart';

class ProfileAccountAction extends StatelessWidget {
  const ProfileAccountAction({
    super.key,
    required this.session,
    required this.onSignIn,
    required this.onSignUp,
    required this.onSignOut,
  });

  final AuthSession session;
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthState>(
      valueListenable: session.state,
      builder: (context, state, _) {
        if (state.isSignedIn) {
          return TextButton(onPressed: onSignOut, child: const Text('Sign out'));
        }

        return Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            TextButton(onPressed: onSignIn, child: const Text('Sign in')),
          ],
        );
      },
    );
  }
}
