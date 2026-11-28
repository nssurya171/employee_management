/// An employee as shown in the app.
///
/// [isHighlighted] and [yearsOfService] come from the API. The app never
/// computes the 5-year rule itself (the backend is the single source of truth).
class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.yearsOfService,
    required this.isActive,
    required this.isHighlighted,
  });

  final int id;
  final String name;
  final String email;
  final String designation;
  final String department;
  final DateTime joiningDate;
  final int yearsOfService;
  final bool isActive;
  final bool isHighlighted;
}
