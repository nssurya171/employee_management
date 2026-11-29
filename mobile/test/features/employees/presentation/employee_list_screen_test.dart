import 'dart:async';

import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/core/theme/app_theme.dart';
import 'package:employee_management/features/employees/data/employee_repository_impl.dart';
import 'package:employee_management/features/employees/domain/employee_filter.dart';
import 'package:employee_management/features/employees/presentation/screens/employee_list_screen.dart';
import 'package:employee_management/features/employees/presentation/widgets/employee_card.dart';
import 'package:employee_management/features/employees/presentation/widgets/employee_list_skeleton.dart';
import 'package:employee_management/features/employees/presentation/widgets/list_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_employee_repository.dart';

Future<void> pumpScreen(WidgetTester tester, FakeEmployeeRepository repo) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const EmployeeListScreen(),
      ),
    ),
  );
}

void main() {
  final everyone = [
    buildEmployee(id: 1, name: 'Ananya Iyer', yearsOfService: 5),
    buildEmployee(
      id: 2,
      name: 'Rahul Menon',
      yearsOfService: 5,
      isHighlighted: true,
    ),
    buildEmployee(
      id: 3,
      name: 'Vikram Shah',
      yearsOfService: 10,
      isActive: false,
    ),
  ];

  testWidgets('shows skeleton cards while loading, then the list', (
    tester,
  ) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..gate = Completer();
    await pumpScreen(tester, repo);

    expect(find.byType(EmployeeListSkeleton), findsOneWidget);
    expect(find.byType(EmployeeCard), findsNothing);

    repo.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeListSkeleton), findsNothing);
    expect(find.byType(EmployeeCard), findsNWidgets(3));
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text(EmployeeCard.highlightTagText), findsOneWidget);
  });

  testWidgets('filter chips request the API with the matching filter', (
    tester,
  ) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..setResult(EmployeeFilter.active, everyone.take(2).toList())
      ..setResult(EmployeeFilter.highlighted, [everyone[1]]);
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();
    expect(repo.calls, [EmployeeFilter.all]);

    await tester.tap(find.byKey(const ValueKey('filter-highlighted')));
    await tester.pumpAndSettle();
    expect(repo.calls.last, EmployeeFilter.highlighted);
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('filter-highlighted')))
          .selected,
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('filter-active')));
    await tester.pumpAndSettle();
    expect(repo.calls.last, EmployeeFilter.active);
    expect(find.byType(EmployeeCard), findsNWidgets(2));

    await tester.tap(find.byKey(const ValueKey('filter-all')));
    await tester.pumpAndSettle();
    expect(repo.calls.last, EmployeeFilter.all);
    expect(find.byType(EmployeeCard), findsNWidgets(3));
  });

  testWidgets('empty state', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..setResult(EmployeeFilter.highlighted, const []);
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filter-highlighted')));
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeCard), findsNothing);
    expect(
      find.text('No active employees with more than 5 years of service.'),
      findsOneWidget,
    );
  });

  testWidgets('error state with retry', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..error = const AppException(
        'Cannot reach the server. Is the API running?',
      );
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(
      find.text('Cannot reach the server. Is the API running?'),
      findsOneWidget,
    );
    expect(find.byType(EmployeeCard), findsNothing);
    expect(repo.calls, hasLength(1)); // no silent auto-retry

    repo.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(2));
    expect(find.byType(EmployeeCard), findsNWidgets(3));
  });

  testWidgets('pull to refresh re-fetches', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone);
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(1));

    repo.setResult(EmployeeFilter.all, [everyone.first]);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(2));
    expect(find.byType(EmployeeCard), findsOneWidget);
  });

  testWidgets('shows the highlight legend under the chips', (tester) async {
    await pumpScreen(tester, FakeEmployeeRepository(employees: everyone));
    await tester.pumpAndSettle();

    final legend = find.text(HighlightLegend.text);
    expect(legend, findsOneWidget);
    expect(
      tester.getTopLeft(legend).dy,
      greaterThan(tester.getBottomLeft(find.byType(ChoiceChip).first).dy),
    );
  });

  testWidgets('count uses meta.total, not the number of cards', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..totalOverride = 42;
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeCard), findsNWidgets(3));
    expect(find.text('Showing 42 employees'), findsOneWidget);
  });

  testWidgets('count follows the filter and is singular for 1', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..setResult(EmployeeFilter.highlighted, [everyone[1]]);
    await pumpScreen(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('Showing 3 employees'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-highlighted')));
    await tester.pumpAndSettle();
    expect(find.text('Showing 1 employee'), findsOneWidget);
  });

  testWidgets('count is hidden while loading and on error', (tester) async {
    final repo = FakeEmployeeRepository(employees: everyone)
      ..gate = Completer();
    await pumpScreen(tester, repo);
    expect(find.byType(EmployeeCount), findsNothing);

    repo.error = const AppException('Server error. Please try again later.');
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCount), findsNothing);
    expect(find.text(HighlightLegend.text), findsOneWidget);
  });

  testWidgets('chips, legend and count are left-aligned with the title', (
    tester,
  ) async {
    await pumpScreen(tester, FakeEmployeeRepository(employees: everyone));
    await tester.pumpAndSettle();

    final titleLeft = tester.getTopLeft(find.text('Employees')).dx;
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('filter-all'))).dx,
      titleLeft,
    );
    expect(
      tester.getTopLeft(find.byType(HighlightLegend)).dx +
          NavigationToolbar.kMiddleSpacing,
      titleLeft,
    );
    expect(tester.getTopLeft(find.text('Showing 3 employees')).dx, titleLeft);
  });
}
