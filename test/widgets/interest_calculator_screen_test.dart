import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interest_calculator/screens/interest_calculator_screen.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: InterestCalculatorScreen(),
      ),
    );
  }

  Future<void> tapVisibleText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('shows validation messages for empty form submission', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tapVisibleText(tester, 'Calculate Interest');

    expect(find.text('Please select a placed date'), findsOneWidget);
    expect(find.text('Please enter an amount'), findsOneWidget);
    expect(find.text('Please enter number of years'), findsOneWidget);
    expect(find.text('Please enter interest rate'), findsOneWidget);
    expect(find.text('Please enter value'), findsOneWidget);
  });

  testWidgets('resets entered form values', (tester) async {
    await pumpScreen(tester);

    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '1000');
    await tester.enterText(fields.at(1), '2');
    await tester.enterText(fields.at(2), '5.5');
    await tester.enterText(fields.at(3), '1');
    await tester.pump();

    await tapVisibleText(tester, 'Reset');

    expect(
      tester.widget<TextFormField>(fields.at(0)).controller?.text,
      isEmpty,
    );
    expect(
      tester.widget<TextFormField>(fields.at(1)).controller?.text,
      isEmpty,
    );
    expect(
      tester.widget<TextFormField>(fields.at(2)).controller?.text,
      isEmpty,
    );
    expect(
      tester.widget<TextFormField>(fields.at(3)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('renders results after a valid calculation', (tester) async {
    await pumpScreen(tester);

    await tapVisibleText(tester, 'Select Date');
    await tapVisibleText(tester, 'OK');

    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '1200');
    await tester.enterText(fields.at(1), '1');
    await tester.enterText(fields.at(2), '12');
    await tester.enterText(fields.at(3), '1');
    await tester.pump();

    await tapVisibleText(tester, 'Calculate Interest');

    expect(find.text('Interest Breakdown'), findsOneWidget);
    expect(find.textContaining('Total Interest Amount:'), findsOneWidget);
  });
}
