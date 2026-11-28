/// The filter chips on the list screen. Each one maps to API query params
/// in the data layer (see EmployeeRepositoryImpl).
enum EmployeeFilter {
  all('All'),
  active('Active'),
  highlighted('Highlighted');

  const EmployeeFilter(this.label);

  final String label;
}
