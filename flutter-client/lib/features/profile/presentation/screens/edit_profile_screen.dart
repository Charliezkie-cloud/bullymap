import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/widgets/discard_changes_dialog.dart';
import 'package:material_ui/material_ui.dart';

class ProfileSaveException implements Exception {
  const ProfileSaveException(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

@immutable
class EditProfileValidators {
  const EditProfileValidators({
    this.firstName,
    this.middleName,
    this.lastName,
    this.suffix,
    this.email,
    this.phone,
    this.location,
  });

  final FormFieldValidator<String>? firstName;
  final FormFieldValidator<String>? middleName;
  final FormFieldValidator<String>? lastName;
  final FormFieldValidator<String>? suffix;
  final FormFieldValidator<String>? email;
  final FormFieldValidator<String>? phone;
  final FormFieldValidator<String>? location;
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.initial,
    required this.onSubmit,
    this.validators = const EditProfileValidators(),
  });

  /// Null = first-time "Set up profile" mode.
  final ProfileViewData? initial;

  /// Persist the values. Throw to signal failure; the screen shows a SnackBar.
  final Future<void> Function(ProfileViewData values) onSubmit;

  final EditProfileValidators validators;

  bool get isSetUp => initial == null;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _suffixOptions = ['Jr.', 'Sr.', 'II', 'III', 'IV', 'V'];
  static const _noSuffix = '';
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _middleName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _birthDate;
  late final TextEditingController _location;
  late final Listenable _fields;
  late ProfileViewData _baseline;
  late String _selectedSuffix;
  DateTime? _birthDateValue;
  bool _isSaving = false;
  Map<String, String> _serverFieldErrors = const {};

  @override
  void initState() {
    super.initState();
    _baseline =
        widget.initial ?? const ProfileViewData(firstName: '', lastName: '');
    _firstName = TextEditingController(text: _baseline.firstName);
    _middleName = TextEditingController(text: _baseline.middleName ?? '');
    _lastName = TextEditingController(text: _baseline.lastName);
    _email = TextEditingController(text: _baseline.email ?? '');
    _phone = TextEditingController(text: _baseline.phone ?? '');
    _location = TextEditingController(text: _baseline.location ?? '');
    _selectedSuffix = _baseline.suffix?.trim() ?? '';
    _birthDateValue = _baseline.birthDate;
    _birthDate = TextEditingController(
      text: _birthDateValue == null
          ? ''
          : ProfileViewData.formatDate(_birthDateValue!),
    );
    _fields = Listenable.merge([
      _firstName,
      _middleName,
      _lastName,
      _email,
      _phone,
      _birthDate,
      _location,
    ]);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _birthDate.dispose();
    _location.dispose();
    super.dispose();
  }

  ProfileViewData get _current {
    return ProfileViewData(
      id: _baseline.id,
      firstName: _firstName.text.trim(),
      middleName: _middleName.text.trim(),
      lastName: _lastName.text.trim(),
      suffix: _selectedSuffix.isEmpty ? null : _selectedSuffix,
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      birthDate: _birthDateValue,
      location: _location.text.trim(),
    );
  }

  // == on ProfileViewData normalizes blanks, so '' and null compare equal.
  bool get _isDirty => _current != _baseline;

  List<String> get _suffixChoices {
    final savedSuffix = _baseline.suffix?.trim() ?? '';
    return [
      ..._suffixOptions,
      if (savedSuffix.isNotEmpty && !_suffixOptions.contains(savedSuffix))
        savedSuffix,
    ];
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
    final fallback = DateTime(now.year - 18, now.month, now.day);
    final current = _birthDateValue;
    final initialDate = (current == null || current.isAfter(now))
        ? fallback
        : current;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _birthDateValue = picked;
      _birthDate.text = ProfileViewData.formatDate(picked);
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
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (_serverFieldErrors.isNotEmpty) {
      setState(() => _serverFieldErrors = const {});
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final values = _current;
    setState(() => _isSaving = true);
    try {
      await widget.onSubmit(values);
      if (!mounted) return;
      _baseline = values;
      Navigator.of(context).pop(values);
    } on ProfileSaveException catch (error) {
      if (!mounted) return;
      if (error.fieldErrors.isNotEmpty) {
        setState(() => _serverFieldErrors = error.fieldErrors);
        _formKey.currentState?.validate();
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      debugPrint('Profile save failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't save your profile. Please try again."),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _onPopInvoked(bool didPop, Object? result) async {
    if (didPop || _isSaving) return;
    final discard = await showDiscardChangesDialog(context);
    // Navigator.pop bypasses PopScope, so this does not re-trigger the prompt.
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _fields,
      builder: (context, _) {
        final isDirty = _isDirty;

        return PopScope<Object?>(
          canPop: !isDirty && !_isSaving,
          onPopInvokedWithResult: _onPopInvoked,
          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.isSetUp ? 'Set up profile' : 'Edit profile'),
            ),
            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextFormField(
                      controller: _firstName,
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'firstName',
                        widget.validators.firstName ??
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
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'middleName',
                        widget.validators.middleName ??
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
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'lastName',
                        widget.validators.lastName ??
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
                        for (final suffix in _suffixChoices)
                          DropdownMenuItem(value: suffix, child: Text(suffix)),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() => _selectedSuffix = value);
                            },
                      validator: _serverAware(
                        'suffix',
                        widget.validators.suffix ??
                            (value) => _maxLength(value, 'Suffix', 20),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'email',
                        widget.validators.email ??
                            (value) {
                              final required = _required(value, 'Email');
                              if (required != null) return required;
                              final email = value!.trim();
                              if (!_emailPattern.hasMatch(email)) {
                                return 'Enter a valid email';
                              }
                              return _maxLength(value, 'Email', 254);
                            },
                      ),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'phone',
                        widget.validators.phone ??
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
                      enabled: !_isSaving,
                      readOnly: true,
                      onTap: _pickBirthDate,
                      decoration: InputDecoration(
                        labelText: 'Birth date',
                        prefixIcon: const Icon(Icons.cake_outlined),
                        suffixIcon: _birthDateValue == null
                            ? null
                            : IconButton(
                                tooltip: 'Clear birth date',
                                onPressed: _isSaving ? null : _clearBirthDate,
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _location,
                      enabled: !_isSaving,
                      validator: _serverAware(
                        'location',
                        widget.validators.location ??
                            (value) => _maxLength(value, 'Location', 255),
                      ),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (isDirty) _submit();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: isDirty && !_isSaving ? _submit : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                      ),
                      child: _isSaving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              widget.isSetUp
                                  ? 'Create profile'
                                  : 'Save changes',
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
