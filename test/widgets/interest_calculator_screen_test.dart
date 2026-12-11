import 'package:material_ui/material_ui.dart';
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

  testWidgets('discloses months the schedule does not cover', (tester) async {
    await pumpScreen(tester);

    await tapVisibleText(tester, 'Select Date');
    await tapVisibleText(tester, 'OK');

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '12000'); // amount
    await tester.enterText(fields.at(1), '1'); // years
    await tester.enterText(fields.at(2), '12'); // rate
    await tester.enterText(fields.at(3), '5'); // every 5 months
    await tester.pump();

    await tapVisibleText(tester, 'Calculate Interest');

    expect(find.textContaining('fall outside the schedule'), findsOneWidget);
    expect(find.textContaining('last 2 months'), findsOneWidget);
  });

  testWidgets('hides the notice when the term divides evenly', (tester) async {
    await pumpScreen(tester);

    await tapVisibleText(tester, 'Select Date');
    await tapVisibleText(tester, 'OK');

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '12000');
    await tester.enterText(fields.at(1), '1');
    await tester.enterText(fields.at(2), '12');
    await tester.enterText(fields.at(3), '3'); // 12 / 3 = 4 payouts exactly
    await tester.pump();

    await tapVisibleText(tester, 'Calculate Interest');

    expect(find.text('Interest Breakdown'), findsOneWidget);
    expect(find.textContaining('fall outside the schedule'), findsNothing);
  });

  testWidgets('rejects a comma used as a decimal separator', (tester) async {
    await pumpScreen(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1,5');
    await tester.pump();

    await tapVisibleText(tester, 'Calculate Interest');

    expect(
      find.text('Enter a valid amount, using . for decimals'),
      findsOneWidget,
    );
  });

  testWidgets('rejects a term beyond the supported maximum', (tester) async {
    await pumpScreen(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '200000');
    await tester.pump();

    await tapVisibleText(tester, 'Calculate Interest');

    expect(find.text('Years must be 100 or less'), findsOneWidget);
  });
}
