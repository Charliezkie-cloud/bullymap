import 'package:bullymap/features/home/data/repositories/map_style_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loadSelection returns the saved style uri', () async {
    SharedPreferences.setMockInitialValues({
      'map_style_uri': MapboxStyles.SATELLITE,
    });

    final styleUri = await MapStyleRepository.instance.loadSelection();

    expect(styleUri, MapboxStyles.SATELLITE);
  });

  test('saveSelection stores a style and removes it for Auto', () async {
    await MapStyleRepository.instance.saveSelection(MapboxStyles.OUTDOORS);
    expect(
      await MapStyleRepository.instance.loadSelection(),
      MapboxStyles.OUTDOORS,
    );

    await MapStyleRepository.instance.saveSelection(null);
    expect(await MapStyleRepository.instance.loadSelection(), isNull);
  });
}
