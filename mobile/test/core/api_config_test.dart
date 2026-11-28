import 'package:employee_management/core/config/api_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default base URL: Android emulator uses 10.0.2.2', () {
    expect(
      ApiConfig.defaultBaseUrlFor(TargetPlatform.android),
      'http://10.0.2.2:8000/api',
    );
  });

  test('default base URL: iOS uses localhost', () {
    expect(
      ApiConfig.defaultBaseUrlFor(TargetPlatform.iOS),
      'http://localhost:8000/api',
    );
  });
}
