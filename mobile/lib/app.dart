import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/employees/presentation/screens/employee_list_screen.dart';

class EmployeeApp extends StatelessWidget {
  const EmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Employees',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const EmployeeListScreen(),
    );
  }
}
