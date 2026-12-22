import 'package:material_ui/material_ui.dart';

/// Returns true when the user chooses to discard.
Future<bool> showDiscardChangesDialog(BuildContext context) async {
  final colorScheme = Theme.of(context).colorScheme;
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your edits to your profile will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: const Text('Discard'),
          ),
        ],
      );
    },
  );
  return discard ?? false;
}
