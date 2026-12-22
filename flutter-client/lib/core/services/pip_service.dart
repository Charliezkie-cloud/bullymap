import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PipService {
  // Constants
  static const MethodChannel _channel = MethodChannel('bullymap/pip');
  static final ValueNotifier<bool> isInPipMode = ValueNotifier(false);

  // States
  static bool _initialized = false;
  static bool _supported = false;

  // Methods
  static Future<void> setNavigationActive(bool active) async {
    await _ensureInitialized();
    if (!_supported) return;

    try {
      await _channel.invokeMethod<void>('setEnabled', active);
    } on PlatformException catch (error) {
      debugPrint('[Pip] setEnabled failed: $error');
    } on MissingPluginException {
      _supported = false;
    }
  }

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler(_onMethodCall);

    try {
      _supported = await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on PlatformException catch (error) {
      debugPrint('[Pip] isSupported failed: $error');
    } on MissingPluginException {
      _supported = false;
    }
  }

  static Future<void> _onMethodCall(MethodCall call) async {
    if (call.method != 'onPipModeChanged') return;
    isInPipMode.value = call.arguments as bool? ?? false;
  }
}
