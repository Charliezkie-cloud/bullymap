import 'package:bullymap/core/auth/auth_session.dart';
import 'package:material_ui/material_ui.dart';

class ProfileAccountAction extends StatelessWidget {
  const ProfileAccountAction({
    super.key,
    required this.session,
    required this.onSignIn,
    required this.onSignOut,
  });

  final AuthSession session;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthState>(
      valueListenable: session.state,
      builder: (context, state, _) {
        return TextButton(
          onPressed: state.isSignedIn ? onSignOut : onSignIn,
          child: Text(state.isSignedIn ? 'Sign out' : 'Sign in'),
        );
      },
    );
  }
}
