import 'package:flutter/foundation.dart';

/// Where the Laravel API lives.
///
/// Override at build/run time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
///
/// Defaults (local dev):
///   - Android emulator: 10.0.2.2 is the emulator's alias for the host machine.
///   - iOS simulator / others: localhost.
class ApiConfig {
  const ApiConfig._();

  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromEnvironment.isNotEmpty) return _fromEnvironment;
    return defaultBaseUrlFor(defaultTargetPlatform);
  }

  @visibleForTesting
  static String defaultBaseUrlFor(TargetPlatform platform) =>
      platform == TargetPlatform.android
      ? 'http://10.0.2.2:8000/api'
      : 'http://localhost:8000/api';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
