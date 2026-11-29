import 'dart:async';

import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/core/theme/app_theme.dart';
import 'package:employee_management/features/agent/data/agent_repository_impl.dart';
import 'package:employee_management/features/agent/domain/agent_answer.dart';
import 'package:employee_management/features/agent/presentation/screens/ask_agent_screen.dart';
import 'package:employee_management/features/employees/data/employee_repository_impl.dart';
import 'package:employee_management/features/employees/presentation/screens/employee_list_screen.dart';
import 'package:employee_management/features/employees/presentation/widgets/employee_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_agent_repository.dart';
import '../../../fakes/fake_employee_repository.dart';

const question = 'Who in Sales has more than 5 years and is active?';

final rahul = buildEmployee(
  id: 2,
  name: 'Rahul Menon',
  yearsOfService: 5,
  isHighlighted: true,
);
final ananya = buildEmployee(id: 1, name: 'Ananya Iyer', yearsOfService: 5);

final answer = AgentAnswer(
  answer: 'One person: Rahul Menon.',
  model: 'gemini-3.5-flash-lite',
  employees: [rahul, ananya],
  toolCalls: const [
    AgentToolCall(
      name: 'search_employees',
      arguments: {'department': 'Sales', 'highlighted': true},
      ok: true,
      resultCount: 1,
    ),
  ],
);

Future<void> pumpAgent(WidgetTester tester, FakeAgentRepository repo) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [agentRepositoryProvider.overrideWithValue(repo)],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: const AskAgentScreen()),
    ),
  );
}

Finder get field => find.byKey(const ValueKey('agent-question-field'));
Finder get askButton => find.byKey(const ValueKey('agent-ask-button'));

// The key is on the FilledButton itself (FilledButton.icon is a ButtonStyleButton).
bool askEnabled(WidgetTester tester) =>
    tester.widget<ButtonStyleButton>(askButton).onPressed != null;

void main() {
  testWidgets('starts idle with suggestions and a disabled Ask button', (
    tester,
  ) async {
    await pumpAgent(tester, FakeAgentRepository(answer: answer));

    expect(find.text('Try asking'), findsOneWidget);
    expect(find.text(question), findsOneWidget);
    expect(askEnabled(tester), isFalse);

    await tester.enterText(field, '  hi ');
    await tester.pump();
    expect(
      askEnabled(tester),
      isFalse,
      reason: 'under 3 characters after trim',
    );

    await tester.enterText(field, 'Who is in HR?');
    await tester.pump();
    expect(askEnabled(tester), isTrue);
  });

  testWidgets('question field is limited to 500 characters', (tester) async {
    await pumpAgent(tester, FakeAgentRepository(answer: answer));
    expect(tester.widget<TextField>(field).maxLength, 500);
  });

  testWidgets('asks, shows loading, then the answer and green cards', (
    tester,
  ) async {
    final repo = FakeAgentRepository(answer: answer)..gate = Completer();
    await pumpAgent(tester, repo);

    await tester.enterText(field, '  $question  ');
    await tester.pump(); // rebuild so Ask is enabled
    await tester.tap(askButton);
    await tester.pump();

    expect(repo.questions, [question]); // trimmed
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      askEnabled(tester),
      isFalse,
      reason: 'no double submit while loading',
    );

    repo.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('One person: Rahul Menon.'), findsOneWidget);
    expect(find.text('Matching employees (2)'), findsOneWidget);
    expect(find.byType(EmployeeCard), findsNWidgets(2));

    // Same card widget: color follows is_highlighted from the backend.
    Card card(int id) =>
        tester.widget<Card>(find.byKey(ValueKey('employee-card-$id')));
    expect(card(2).color, AppColors.highlightBackground);
    expect(card(1).color, isNot(AppColors.highlightBackground));
    expect(find.text(EmployeeCard.highlightTagText), findsOneWidget);
  });

  testWidgets('tool calls are listed under "How this was answered"', (
    tester,
  ) async {
    await pumpAgent(tester, FakeAgentRepository(answer: answer));
    await tester.enterText(field, question);
    await tester.pump(); // rebuild so Ask is enabled
    await tester.tap(askButton);
    await tester.pumpAndSettle();

    // The page ListView is the outermost Scrollable (the TextField has its own).
    final panel = find.text('How this was answered (1 step)');
    await tester.scrollUntilVisible(
      panel,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Fully on screen before tapping, or the tap can land off the edge.
    await tester.ensureVisible(panel);
    await tester.pumpAndSettle();
    await tester.tap(panel);
    await tester.pumpAndSettle();

    // The rows are part of the expanded panel, so they now exist.
    final step = find.text(
      'search_employees(department: Sales, highlighted: true) → 1 found',
    );
    await tester.ensureVisible(step);
    expect(step, findsOneWidget);
  });

  testWidgets('answer without employees shows no employee section', (
    tester,
  ) async {
    final repo = FakeAgentRepository(
      answer: const AgentAnswer(
        answer: 'There are 20 employees.',
        employees: [],
        toolCalls: [],
      ),
    );
    await pumpAgent(tester, repo);
    await tester.enterText(field, 'How many employees?');
    await tester.pump(); // rebuild so Ask is enabled
    await tester.tap(askButton);
    await tester.pumpAndSettle();

    expect(find.text('There are 20 employees.'), findsOneWidget);
    expect(find.textContaining('Matching employees'), findsNothing);
    expect(find.byType(EmployeeCard), findsNothing);
  });

  testWidgets('tapping a suggestion asks it', (tester) async {
    final repo = FakeAgentRepository(answer: answer);
    await pumpAgent(tester, repo);

    await tester.tap(find.text(question));
    await tester.pumpAndSettle();

    expect(repo.questions, [question]);
    expect(find.text('One person: Rahul Menon.'), findsOneWidget);
  });

  testWidgets('error shows the message and Retry re-asks the same question', (
    tester,
  ) async {
    final repo = FakeAgentRepository(answer: answer)
      ..error = const AppException(
        'The AI assistant is unavailable right now. Please try again later.',
      );
    await pumpAgent(tester, repo);

    await tester.enterText(field, question);
    await tester.pump(); // rebuild so Ask is enabled
    await tester.tap(askButton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'The AI assistant is unavailable right now. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.byType(EmployeeCard), findsNothing);

    repo.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repo.questions, [question, question]);
    expect(find.text('One person: Rahul Menon.'), findsOneWidget);
  });

  testWidgets('leaving the screen while loading does not crash', (
    tester,
  ) async {
    final repo = FakeAgentRepository(answer: answer)..gate = Completer();
    await pumpAgent(tester, repo);
    await tester.enterText(field, question);
    await tester.pump(); // rebuild so Ask is enabled
    await tester.tap(askButton);
    await tester.pump();

    await tester.pumpWidget(const SizedBox()); // screen + provider disposed
    repo.gate!.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('Ask AI button on the employee list opens the screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employeeRepositoryProvider.overrideWithValue(
            FakeEmployeeRepository(employees: [rahul]),
          ),
          agentRepositoryProvider.overrideWithValue(
            FakeAgentRepository(answer: answer),
          ),
        ],
        retry: (_, _) => null,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const EmployeeListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-ask-ai')));
    await tester.pumpAndSettle();

    expect(find.byType(AskAgentScreen), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget); // app bar title

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeListScreen), findsOneWidget);
  });

  testWidgets(
    'shows the question as a bubble, clears the box, and shows the model',
    (tester) async {
      await pumpAgent(tester, FakeAgentRepository(answer: answer));

      await tester.enterText(field, question);
      await tester.pump(); // rebuild so Ask is enabled
      await tester.tap(askButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('agent-question-bubble')),
          matching: find.text(question),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('gemini-3.5-flash-lite'), findsOneWidget);
    },
  );

  testWidgets('idle screen explains what the assistant can do', (tester) async {
    await pumpAgent(tester, FakeAgentRepository(answer: answer));

    expect(find.text('Ask about your team'), findsOneWidget);
    expect(find.textContaining('only read'), findsOneWidget);
    // Suggestions are full rows, so long questions are not cut off.
    expect(find.widgetWithText(ListTile, question), findsOneWidget);
  });
}
