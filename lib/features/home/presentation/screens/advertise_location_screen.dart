import 'package:bullymap/core/services/location_service.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_chips.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

typedef CaptureLocation =
    Future<({double latitude, double longitude})> Function();

@immutable
class AdvertiseLocationValues {
  const AdvertiseLocationValues({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.email,
    this.address,
    this.phone,
    this.logoUrl,
  });

  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String email;
  final String? address;
  final String? phone;
  final String? logoUrl;
}

class AdvertiseLocationScreen extends StatefulWidget {
  // Constants
  final Future<void> Function(AdvertiseLocationValues values) onSubmit;
  final String? initialCategory;
  final CaptureLocation? captureLocation;

  const AdvertiseLocationScreen({
    super.key,
    required this.onSubmit,
    this.initialCategory,
    this.captureLocation,
  });

  // Widget methods
  @override
  State<AdvertiseLocationScreen> createState() =>
      _AdvertiseLocationScreenState();
}

class _AdvertiseLocationScreenState extends State<AdvertiseLocationScreen> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _logoUrl = TextEditingController();

  late final List<String> _categories;
  late String _category;
  ({double latitude, double longitude})? _location;
  String? _locationError;
  bool _isLocating = true;
  bool _isSaving = false;
  bool _permissionPermanentlyDenied = false;

  // Methods
  @override
  void initState() {
    super.initState();
    _categories = MapCategoryChips.defaultCategories
        .map((category) => category.label)
        .toList();

    final initial = widget.initialCategory;
    _category = initial != null && _categories.contains(initial)
        ? initial
        : _categories.first;

    _capture();
  }

  Future<void> _capture() async {
    setState(() {
      _isLocating = true;
      _locationError = null;
      _permissionPermanentlyDenied = false;
    });

    final capture = widget.captureLocation ?? _captureCurrentLocation;

    try {
      final location = await capture();
      if (!mounted) return;

      setState(() {
        _location = location;
        _isLocating = false;
      });
    } catch (error) {
      debugPrint('Advertise location capture failed: $error');
      if (!mounted) return;

      final captureError = error is _LocationCaptureException ? error : null;
      setState(() {
        _isLocating = false;
        _location = null;
        _permissionPermanentlyDenied = captureError?.permanentlyDenied ?? false;
        _locationError = captureError?.message ?? "Couldn't get your current location. Check location services and try again.";
      });
    }
  }

  static Future<({double latitude, double longitude})>
  _captureCurrentLocation() async {
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) {
      throw _LocationCaptureException(
        'Location permission is required to capture your business location.',
        permanentlyDenied: status.isPermanentlyDenied,
      );
    }

    try {
      final position = await LocationService.getCurrentLocation();
      return (latitude: position.latitude, longitude: position.longitude);
    } catch (_) {
      throw _LocationCaptureException(
        "Couldn't get your current location. Check location services and try again.",
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final location = _location;
    if (location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Capture your location before submitting.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await widget.onSubmit(
        AdvertiseLocationValues(
          name: _name.text.trim(),
          category: _category,
          latitude: location.latitude,
          longitude: location.longitude,
          email: _email.text.trim(),
          address: _clean(_address.text),
          phone: _clean(_phone.text),
          logoUrl: _clean(_logoUrl.text),
        ),
      );
      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      debugPrint('Advertise save failed: $error');
      if (!mounted) return;

      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't save your location. Try again."),
        ),
      );
    }
  }

  static String? _clean(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  // Widget methods
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _logoUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Advertise your location')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(
                'Add your business so it appears in the category chips.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                decoration: const InputDecoration(
                  labelText: 'Location name',
                  hintText: 'e.g. Mango Eatery',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your location name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() => _category = value);
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(254)],
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  hintText: 'business@example.com',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) {
                    return 'Enter your email address';
                  }
                  if (!_emailPattern.hasMatch(email)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                decoration: const InputDecoration(
                  labelText: 'Address (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(30)],
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _logoUrl,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(500)],
                decoration: const InputDecoration(
                  labelText: 'Logo URL (optional)',
                  hintText: 'https://example.com/logo.png',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              _LocationCard(
                isLocating: _isLocating,
                location: _location,
                errorMessage: _locationError,
                permanentlyDenied: _permissionPermanentlyDenied,
                onRetry: _capture,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(_isSaving ? 'Saving...' : 'Submit location'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  // Constants
  final bool isLocating;
  final ({double latitude, double longitude})? location;
  final String? errorMessage;
  final bool permanentlyDenied;
  final VoidCallback onRetry;

  const _LocationCard({
    required this.isLocating,
    required this.location,
    required this.errorMessage,
    required this.permanentlyDenied,
    required this.onRetry,
  });

  // Methods
  Future<void> _openSettings() => openAppSettings();

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: _buildContent(theme),
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (isLocating) {
      return const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Expanded(child: Text('Finding your current location...')),
        ],
      );
    }

    final coordinate = location;
    if (coordinate != null) {
      return _buildCaptured(theme, coordinate);
    }

    return _buildError(theme);
  }

  Widget _buildCaptured(
    ThemeData theme,
    ({double latitude, double longitude}) coordinate,
  ) {
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.location_on_outlined, color: colors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Location captured',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${coordinate.latitude.toStringAsFixed(6)}, '
                '${coordinate.longitude.toStringAsFixed(6)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildError(ThemeData theme) {
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colors.error),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                errorMessage ?? "Couldn't get your current location.",
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            if (permanentlyDenied)
              TextButton(
                onPressed: _openSettings,
                child: const Text('Open settings'),
              ),
          ],
        ),
      ],
    );
  }
}

class _LocationCaptureException implements Exception {
  const _LocationCaptureException(
    this.message, {
    this.permanentlyDenied = false,
  });

  final String message;
  final bool permanentlyDenied;
}
