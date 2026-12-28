class Env {
  static const mapBoxAccessToken = String.fromEnvironment("MAPBOX_ACCESS_TOKEN");
  static const apiBaseUrl = String.fromEnvironment("API_BASE_URL");

  static bool get hasValidApiBaseUrl {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri != null &&
        uri.isAbsolute &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty;
  }

  static void validate() {
    if (mapBoxAccessToken.isEmpty || !mapBoxAccessToken.startsWith("pk")) {
      throw StateError(
        'Missing or invalid MAPBOX_ACCESS_TOKEN.'
        'Run with --dart-define-from-file=env.json',
      );
    }
  }
}