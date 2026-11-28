import '../domain/employee.dart';

/// Employee + manual JSON parsing (no code generation).
class EmployeeModel extends Employee {
  const EmployeeModel({
    required super.id,
    required super.name,
    required super.email,
    required super.designation,
    required super.department,
    required super.joiningDate,
    required super.yearsOfService,
    required super.isActive,
    required super.isHighlighted,
  });

  /// Throws [FormatException] if a required field is missing or has the
  /// wrong type, so bad data fails loudly instead of showing wrong colors.
  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    T field<T>(String key) {
      final value = json[key];
      if (value is T) return value;
      throw FormatException(
        'Employee field "$key" is missing or invalid: $value',
      );
    }

    return EmployeeModel(
      id: field<int>('id'),
      name: field<String>('name'),
      email: field<String>('email'),
      designation: field<String>('designation'),
      department: field<String>('department'),
      // "2021-06-15" -> local midnight; date only, used for display.
      joiningDate: DateTime.parse(field<String>('joining_date')),
      yearsOfService: field<int>('years_of_service'),
      isActive: field<bool>('is_active'),
      isHighlighted: field<bool>('is_highlighted'),
    );
  }
}
