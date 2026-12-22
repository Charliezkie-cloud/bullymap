import 'package:shared_preferences/shared_preferences.dart';

class MapStyleRepository {
  static final MapStyleRepository instance = MapStyleRepository();

  static const _styleUriKey = 'map_style_uri';

  Future<String?> loadSelection() async =>
      (await SharedPreferences.getInstance()).getString(_styleUriKey);

  Future<void> saveSelection(String? styleUri) async {
    final prefs = await SharedPreferences.getInstance();

    if (styleUri == null) {
      await prefs.remove(_styleUriKey);
      return;
    }

    await prefs.setString(_styleUriKey, styleUri);
  }
}
