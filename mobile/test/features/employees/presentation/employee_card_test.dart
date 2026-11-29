import 'package:employee_management/core/theme/app_theme.dart';
import 'package:employee_management/features/employees/domain/employee.dart';
import 'package:employee_management/features/employees/presentation/widgets/employee_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_employee_repository.dart';

Future<void> pumpCard(WidgetTester tester, Employee employee) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: EmployeeCard(employee: employee)),
    ),
  );
}

Card cardOf(WidgetTester tester, int id) =>
    tester.widget<Card>(find.byKey(ValueKey('employee-card-$id')));

void main() {
  testWidgets('highlighted employee renders green with the 5+ yrs tag', (
    tester,
  ) async {
    await pumpCard(
      tester,
      buildEmployee(id: 1, yearsOfService: 6, isHighlighted: true),
    );

    final card = cardOf(tester, 1);
    expect(card.color, AppColors.highlightBackground);
    expect(
      (card.shape! as RoundedRectangleBorder).side.color,
      AppColors.highlightBorder,
    );
    expect(find.text(EmployeeCard.highlightTagText), findsOneWidget);
  });

  testWidgets('non-highlighted employee is not green and has no tag', (
    tester,
  ) async {
    await pumpCard(tester, buildEmployee(id: 2, isHighlighted: false));

    expect(cardOf(tester, 2).color, isNot(AppColors.highlightBackground));
    expect(find.text(EmployeeCard.highlightTagText), findsNothing);
  });

  testWidgets(
    'app follows is_highlighted, not years: 10-year inactive is not green',
    (tester) async {
      await pumpCard(
        tester,
        buildEmployee(
          id: 3,
          yearsOfService: 10,
          isActive: false,
          isHighlighted: false,
        ),
      );

      expect(cardOf(tester, 3).color, isNot(AppColors.highlightBackground));
      expect(find.text(EmployeeCard.highlightTagText), findsNothing);
      expect(find.text('Inactive'), findsOneWidget);
    },
  );

  testWidgets(
    'app follows is_highlighted, not years: exactly 5 years is not green',
    (tester) async {
      await pumpCard(
        tester,
        buildEmployee(id: 4, yearsOfService: 5, isHighlighted: false),
      );

      expect(cardOf(tester, 4).color, isNot(AppColors.highlightBackground));
    },
  );

  testWidgets(
    'shows name, designation, department, joining date, years, status',
    (tester) async {
      await pumpCard(
        tester,
        buildEmployee(
          id: 5,
          name: 'Meera Pillai',
          designation: 'Software Engineer',
          department: 'Engineering',
          joiningDate: DateTime(2021, 12, 28),
          yearsOfService: 4,
        ),
      );

      expect(find.text('Meera Pillai'), findsOneWidget);
      expect(find.text('Software Engineer'), findsOneWidget);
      expect(find.text('Engineering'), findsOneWidget);
      expect(find.text('MP'), findsOneWidget); // initials avatar
      expect(find.text('Joined 28 Dec 2021'), findsOneWidget);
      expect(find.text('4 years'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
    },
  );

  testWidgets('avatar is green for highlighted employees', (tester) async {
    await pumpCard(
      tester,
      buildEmployee(id: 6, name: 'Rahul Menon', isHighlighted: true),
    );

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, AppColors.highlightBorder);
    expect(find.text('RM'), findsOneWidget);
  });

  test('initials', () {
    expect(EmployeeCard.initials('Ananya Iyer'), 'AI');
    expect(EmployeeCard.initials('  mary  jane  watson '), 'MW');
    expect(EmployeeCard.initials('Cher'), 'C');
    expect(EmployeeCard.initials(''), '?');
  });

  test('years label', () {
    expect(EmployeeCard.yearsLabel(0), '0 years');
    expect(EmployeeCard.yearsLabel(1), '1 year');
    expect(EmployeeCard.yearsLabel(7), '7 years');
  });
}
