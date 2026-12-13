import 'package:bullymap/app/routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class NotFoundScreen extends StatelessWidget {
  final Exception? error;

  const NotFoundScreen({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text('Page Not Found', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  error?.toString() ?? 'The requested page could not be found.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.go(Routes.home),
                  icon: const Icon(Icons.home),
                  label: const Text('Go to Home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
