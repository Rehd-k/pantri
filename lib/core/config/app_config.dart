/// App-wide configuration for the Pantri Flutter client.
abstract final class AppConfig {
  /// NestJS API base URL (no trailing slash).
  ///
  /// Override at build time:
  /// `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1`
  ///
  /// Hosts:
  /// - Physical phone, same Wi-Fi as this PC: `http://192.168.1.180:3000/api/v1`
  /// - Physical phone on mobile data, with USB/wireless debugging:
  ///   `adb reverse tcp:3000 tcp:3000` then `http://127.0.0.1:3000/api/v1`
  /// - Android emulator: `http://10.0.2.2:3000/api/v1`
  /// - iOS simulator / desktop: `http://localhost:3000/api/v1`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend.joinpantri.com/api/v1',
  );

  /// Extra bases tried in debug builds only when [apiBaseUrl] cannot be reached.
  static const List<String> debugFallbackBaseUrls = [
    'http://127.0.0.1:3000/api/v1',
    'http://10.0.2.2:3000/api/v1',
  ];

  static const String shareBaseUrl = String.fromEnvironment(
    'APP_SHARE_BASE_URL',
    defaultValue: 'https://joinpantri.com',
  );

  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  /// Google OAuth "Web application" client ID. The backend verifies Google ID
  /// tokens against it (`GOOGLE_CLIENT_IDS`), and Android requires it.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '669940134407-6t2vgbg8fiudkptsvkf7ej2spkrrn7rl.apps.googleusercontent.com',
  );

  /// Google OAuth iOS client ID (`CLIENT_ID` in GoogleService-Info.plist).
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '669940134407-1a3od2l6gq2tc6ngedftjh2doqctf454.apps.googleusercontent.com',
  );

  static const String privacyPolicyUrl = '$shareBaseUrl/privacy';
  static const String termsUrl = '$shareBaseUrl/terms';
  static const String supportEmail = 'support@joinpantri.com';
}
