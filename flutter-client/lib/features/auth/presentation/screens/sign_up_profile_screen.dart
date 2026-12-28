import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/auth/data/repositories/auth_repository.dart';
import 'package:material_ui/material_ui.dart';

class SignUpProfileScreen extends StatefulWidget {
  const SignUpProfileScreen({
    super.key,
    required this.email,
    required this.onSubmit,
  });

  final String email;
  final Future<void> Function(Profile profile) onSubmit;

  @override
  State<SignUpProfileScreen> createState() => _SignUpProfileScreenState();
}

class _SignUpProfileScreenState extends State<SignUpProfileScreen> {
  static const _suffixOptions = ['Jr.', 'Sr.', 'II', 'III', 'IV', 'V'];
  static const _noSuffix = '';
  static const _visibleServerFields = {
    'firstName',
    'middleName',
    'lastName',
    'suffix',
    'phone',
    'birthDate',
    'location',
  };
  static const _credentialServerFields = {
    'email',
    'password',
    'confirmPassword',
  };

  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _birthDate = TextEditingController();
  final _location = TextEditingController();
  DateTime? _birthDateValue;
  String _selectedSuffix = _noSuffix;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _serverFieldErrors = const {};

  @override
  void dispose() {
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _birthDate.dispose();
    _location.dispose();
    super.dispose();
  }

  Profile get _profile {
    return Profile(
      firstName: _firstName.text.trim(),
      middleName: _middleName.text.trim(),
      lastName: _lastName.text.trim(),
      suffix: _selectedSuffix.isEmpty ? null : _selectedSuffix,
      email: widget.email.trim(),
      phone: _phone.text.trim(),
      birthDate: _birthDateValue,
      location: _location.text.trim(),
    );
  }

  String? _required(String? value, String label) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? '$label is required' : null;
  }

  String? _maxLength(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    return text.length > maxLength ? '$label is too long' : null;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final current = _birthDateValue;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _birthDateValue = picked;
      _birthDate.text = MaterialLocalizations.of(context)
          .formatMediumDate(picked);
    });
  }

  void _clearBirthDate() {
    setState(() {
      _birthDateValue = null;
      _birthDate.text = '';
    });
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
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (_serverFieldErrors.isNotEmpty || _errorMessage != null) {
      setState(() {
        _serverFieldErrors = const {};
        _errorMessage = null;
      });
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final profile = _profile;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(profile);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthSignUpException catch (error) {
      if (!mounted) return;
      final visibleErrors = Map<String, String>.fromEntries(
        error.fieldErrors.entries.where(
          (entry) => _visibleServerFields.contains(entry.key),
        ),
      );
      String? credentialError;
      for (final entry in error.fieldErrors.entries) {
        if (_credentialServerFields.contains(entry.key)) {
          credentialError = entry.value;
          break;
        }
      }
      setState(() {
        _serverFieldErrors = visibleErrors;
        _errorMessage =
            credentialError ?? (visibleErrors.isEmpty ? error.message : null);
      });
      if (visibleErrors.isNotEmpty) {
        _formKey.currentState?.validate();
      }
    } catch (error) {
      debugPrint('Sign-up failed unexpectedly: $error');
      if (!mounted) return;
      setState(
        () => _errorMessage = "Couldn't create your account. Please try again.",
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope<Object?>(
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Set up your profile')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Finish your profile to create your account.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  child: Text(
                    widget.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Use Back to change your email.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AutofillGroup(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _firstName,
                        enabled: !_isSubmitting,
                        validator: _serverAware(
                          'firstName',
                          (value) =>
                              _required(value, 'First name') ??
                              _maxLength(value, 'First name', 100),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.givenName],
                        decoration: const InputDecoration(
                          labelText: 'First name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _middleName,
                        enabled: !_isSubmitting,
                        validator: _serverAware(
                          'middleName',
                          (value) => _maxLength(value, 'Middle name', 100),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Middle name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _lastName,
                        enabled: !_isSubmitting,
                        validator: _serverAware(
                          'lastName',
                          (value) =>
                              _required(value, 'Last name') ??
                              _maxLength(value, 'Last name', 100),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.familyName],
                        decoration: const InputDecoration(
                          labelText: 'Last name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSuffix,
                        decoration: const InputDecoration(
                          labelText: 'Suffix',
                          prefixIcon: Icon(Icons.tag),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: _noSuffix,
                            child: Text('None'),
                          ),
                          for (final suffix in _suffixOptions)
                            DropdownMenuItem(
                              value: suffix,
                              child: Text(suffix),
                            ),
                        ],
                        onChanged: _isSubmitting
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() => _selectedSuffix = value);
                              },
                        validator: _serverAware(
                          'suffix',
                          (value) => _maxLength(value, 'Suffix', 20),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phone,
                        enabled: !_isSubmitting,
                        validator: _serverAware(
                          'phone',
                          (value) => _maxLength(value, 'Phone', 30),
                        ),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _birthDate,
                        enabled: !_isSubmitting,
                        readOnly: true,
                        onTap: _pickBirthDate,
                        validator: _serverAware('birthDate', (_) => null),
                        decoration: InputDecoration(
                          labelText: 'Birth date',
                          prefixIcon: const Icon(Icons.cake_outlined),
                          suffixIcon: _birthDateValue == null
                              ? null
                              : IconButton(
                                  tooltip: 'Clear birth date',
                                  onPressed: _isSubmitting
                                      ? null
                                      : _clearBirthDate,
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _location,
                        enabled: !_isSubmitting,
                        validator: _serverAware(
                          'location',
                          (value) => _maxLength(value, 'Location', 255),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  child: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
