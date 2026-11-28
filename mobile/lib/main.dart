import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers automatically by default. We turn
      // that off so a failed request shows the error state with a Retry button
      // instead of silently looping.
      retry: (_, _) => null,
      child: const EmployeeApp(),
    ),
  );
}
