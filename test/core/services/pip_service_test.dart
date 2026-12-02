import 'package:bullymap/core/services/pip_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('bullymap/pip');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    PipService.isInPipMode.value = false;
    messenger.setMockMethodCallHandler(channel, null);
  });

  testWidgets('forwards navigation state and PiP mode changes', (tester) async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'isSupported') return true;
      return null;
    });

    await PipService.setNavigationActive(true);

    expect(
      calls.map((call) => call.method),
      containsAll(['isSupported', 'setEnabled']),
    );
    expect(calls.last.method, 'setEnabled');
    expect(calls.last.arguments, true);

    ServicesBinding.instance.channelBuffers.push(
      'bullymap/pip',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onPipModeChanged', true),
      ),
      (_) {},
    );
    await tester.pump();

    expect(PipService.isInPipMode.value, isTrue);
  });
}
