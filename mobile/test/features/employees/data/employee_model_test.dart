import 'package:employee_management/features/employees/data/employee_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> employeeJson({
  Map<String, dynamic> overrides = const {},
}) => {
  'id': 2,
  'name': 'Rahul Menon',
  'email': 'rahul.menon@example.com',
  'designation': 'Sales Lead',
  'department': 'Sales',
  'joining_date': '2021-11-27',
  'years_of_service': 5,
  'is_active': true,
  'is_highlighted': true,
  'created_at': '2026-11-28T06:59:44+00:00',
  'updated_at': '2026-11-28T06:59:44+00:00',
  ...overrides,
};

void main() {
  test('parses the API payload', () {
    final e = EmployeeModel.fromJson(employeeJson());

    expect(e.id, 2);
    expect(e.name, 'Rahul Menon');
    expect(e.email, 'rahul.menon@example.com');
    expect(e.designation, 'Sales Lead');
    expect(e.department, 'Sales');
    expect(e.joiningDate, DateTime(2021, 11, 27));
    expect(e.yearsOfService, 5);
    expect(e.isActive, isTrue);
    expect(e.isHighlighted, isTrue);
  });

  test('takes is_highlighted from the API as-is (no local rule)', () {
    // 10 years and active, but the API says not highlighted -> trust the API.
    final e = EmployeeModel.fromJson(
      employeeJson(
        overrides: {
          'joining_date': '2016-01-01',
          'years_of_service': 10,
          'is_highlighted': false,
        },
      ),
    );

    expect(e.isHighlighted, isFalse);
  });

  test('throws FormatException when a field is missing', () {
    final json = employeeJson()..remove('is_highlighted');
    expect(() => EmployeeModel.fromJson(json), throwsFormatException);
  });

  test('throws FormatException when a field has the wrong type', () {
    final json = employeeJson(overrides: {'is_active': 1});
    expect(() => EmployeeModel.fromJson(json), throwsFormatException);
  });
}
