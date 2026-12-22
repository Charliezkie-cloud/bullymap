import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class FeedbackSection extends StatelessWidget {
  // Constants
  static const _feedbackEmail = 'charleshenrytinoy8@gmail.com';

  const FeedbackSection({super.key});

  // Methods
  void _showFeedbackDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Send feedback'),
          content: const Text('Email your feedback to $_feedbackEmail.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => _copyEmail(context, dialogContext),
              child: const Text('Copy'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _copyEmail(
    BuildContext context,
    BuildContext dialogContext,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(dialogContext);

    await Clipboard.setData(const ClipboardData(text: _feedbackEmail));
    messenger.showSnackBar(
      const SnackBar(content: Text('Email address copied')),
    );
  }

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.feedback_outlined),
      title: const Text('Send feedback'),
      subtitle: const Text('Report a bug or suggest a feature'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _showFeedbackDialog(context),
    );
  }
}
