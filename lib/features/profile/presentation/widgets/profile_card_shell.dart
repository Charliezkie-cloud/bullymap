import 'package:material_ui/material_ui.dart';

class ProfileCardShell extends StatelessWidget {
  const ProfileCardShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
