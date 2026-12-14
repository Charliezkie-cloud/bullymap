import 'package:bullymap/core/services/location_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('flutter.baseflow.com/geolocator');
  const statusChannel = EventChannel(
    'flutter.baseflow.com/geolocator_service_updates',
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  MockStreamHandlerEventSink? eventSink;
  var serviceEnabled = false;

  setUp(() {
    LocationService.isServiceEnabled.value = true;
    serviceEnabled = false;

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == 'isLocationServiceEnabled') return serviceEnabled;
      return null;
    });
    messenger.setMockStreamHandler(
      statusChannel,
      MockStreamHandler.inline(
        onListen: (_, events) {
          eventSink = events;
        },
        onCancel: (_) {
          eventSink = null;
        },
      ),
    );
  });

  tearDown(() async {
    await LocationService.stopWatchingServiceStatus();
    LocationService.isServiceEnabled.value = true;
    messenger.setMockMethodCallHandler(methodChannel, null);
    messenger.setMockStreamHandler(statusChannel, null);
  });

  test('tracks the initial service state and later changes', () async {
    await LocationService.watchServiceStatus();

    expect(LocationService.isServiceEnabled.value, isFalse);
    expect(eventSink, isNotNull);

    eventSink!.success(ServiceStatus.enabled.index);
    await pumpEventQueue();
    expect(LocationService.isServiceEnabled.value, isTrue);

    eventSink!.success(ServiceStatus.disabled.index);
    await pumpEventQueue();
    expect(LocationService.isServiceEnabled.value, isFalse);

    serviceEnabled = true;
    await LocationService.refreshServiceStatus();
    expect(LocationService.isServiceEnabled.value, isTrue);

    await LocationService.stopWatchingServiceStatus();
    expect(eventSink, isNull);
  });
}
