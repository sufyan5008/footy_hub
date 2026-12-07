class ApiConstants {
  /// Pass your own key at build time:
  /// flutter run --dart-define=API_SPORTS_KEY=your_key
  static const String apiKey = String.fromEnvironment('API_SPORTS_KEY');

  static const String baseUrl = 'https://v3.football.api-sports.io/';
  static const Map<String, String> headers = {
    'x-apisports-key': apiKey,
  };
}
