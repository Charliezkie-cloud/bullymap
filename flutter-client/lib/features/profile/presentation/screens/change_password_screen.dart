import 'package:material_ui/material_ui.dart';

typedef ChangePasswordCallback = Future<void> Function({
  required String currentPassword,
  required String newPassword,
  required String confirmPassword,
});

class ChangePasswordException implements Exception {
  const ChangePasswordException(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.onSubmit});

  /// Persist the password on the server. Throw [ChangePasswordException] to
  /// show the failure on this form; success pops with `true`.
  final ChangePasswordCallback onSubmit;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirmation = true;
  bool _isSaving = false;
  Map<String, String> _serverFieldErrors = const {};

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _validateCurrent(String? value) {
    return (value ?? '').isEmpty ? 'Current password is required' : null;
  }

  String? _validateNewPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'New password is required';
    if (password.trim().isEmpty) {
      return 'Password cannot contain only whitespace';
    }
    if (password.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (password.length > 128) {
      return 'Password must be at most 128 characters';
    }
    return null;
  }

  String? _validateConfirmation(String? value) {
    if ((value ?? '').isEmpty) return 'Confirm your new password';
    if (value != _newPassword.text) return 'Passwords do not match';
    return null;
  }

  FormFieldValidator<String> _serverAware(
    String field,
    FormFieldValidator<String> validator,
  ) {
    return (value) {
      final serverError = _serverFieldErrors[field];
      if (serverError != null) return serverError;
      return validator(value);
    };
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (_serverFieldErrors.isNotEmpty) {
      setState(() => _serverFieldErrors = const {});
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSubmit(
        currentPassword: _currentPassword.text,
        newPassword: _newPassword.text,
        confirmPassword: _confirmPassword.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ChangePasswordException catch (error) {
      if (!mounted) return;
      if (error.fieldErrors.isNotEmpty) {
        setState(() => _serverFieldErrors = error.fieldErrors);
        _formKey.currentState?.validate();
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      debugPrint('Password change failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't change your password. Please try again."),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope<Object?>(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Change password')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Enter your current password and choose a new one.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                AutofillGroup(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _currentPassword,
                        enabled: !_isSaving,
                        validator: _serverAware(
                          'currentPassword',
                          _validateCurrent,
                        ),
                        obscureText: _obscureCurrent,
                        keyboardType: TextInputType.visiblePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Current password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscureCurrent
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: _isSaving
                                ? null
                                : () => setState(
                                    () => _obscureCurrent = !_obscureCurrent,
                                  ),
                            icon: Icon(
                              _obscureCurrent
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _newPassword,
                        enabled: !_isSaving,
                        validator: _serverAware(
                          'newPassword',
                          _validateNewPassword,
                        ),
                        obscureText: _obscureNew,
                        keyboardType: TextInputType.visiblePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: 'New password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscureNew
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: _isSaving
                                ? null
                                : () => setState(
                                    () => _obscureNew = !_obscureNew,
                                  ),
                            icon: Icon(
                              _obscureNew
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmPassword,
                        enabled: !_isSaving,
                        validator: _serverAware(
                          'confirmPassword',
                          _validateConfirmation,
                        ),
                        obscureText: _obscureConfirmation,
                        keyboardType: TextInputType.visiblePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Confirm new password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirmation
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: _isSaving
                                ? null
                                : () => setState(
                                    () => _obscureConfirmation =
                                        !_obscureConfirmation,
                                  ),
                            icon: Icon(
                              _obscureConfirmation
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  child: _isSaving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Change password'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
