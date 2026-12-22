import 'package:bullymap/core/services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showLocationServiceDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => const LocationServiceDialog(),
  );
}

class LocationServiceDialog extends StatefulWidget {
  const LocationServiceDialog({super.key});

  @override
  State<LocationServiceDialog> createState() => _LocationServiceDialogState();
}

class _LocationServiceDialogState extends State<LocationServiceDialog> {
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    LocationService.isServiceEnabled.addListener(_onServiceStatusChanged);
    _onServiceStatusChanged();
  }

  void _onServiceStatusChanged() {
    if (!LocationService.isServiceEnabled.value) return;

    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _isClosing || !LocationService.isServiceEnabled.value) {
          return;
        }

        _close();
      })
      ..scheduleFrame();
  }

  void _close() {
    if (_isClosing) return;

    _isClosing = true;
    Navigator.of(context).pop();
  }

  Future<void> _openLocationSettings() async {
    var opened = false;
    try {
      opened = await Geolocator.openLocationSettings();
    } catch (error) {
      debugPrint('Location settings launch failed: $error');
    }

    if (opened || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open location settings.')),
    );
  }

  @override
  void dispose() {
    LocationService.isServiceEnabled.removeListener(_onServiceStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Location Services Required'),
      content: const Text(
        'BullyMap needs location services to show your current position '
        'and help you navigate. Please turn on location services in your '
        'device settings.',
      ),
      actions: [
        TextButton(onPressed: _close, child: const Text('Cancel')),
        FilledButton(
          onPressed: _openLocationSettings,
          child: const Text('Open Settings'),
        ),
      ],
    );
  }
}
