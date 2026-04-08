import 'package:flutter_test/flutter_test.dart';
import 'package:interest_calculator/models/interest_calculation.dart';
import 'package:interest_calculator/services/interest_calculator_service.dart';

void main() {
  const service = InterestCalculatorService();

  group('InterestCalculatorService', () {
    test('calculates monthly payouts for dates on or before the 15th', () {
      final result = service.calculate(
        InterestCalculationInput(
          placedDate: DateTime(2025, 1, 10),
          amount: 1200,
          years: 1,
          interestRate: 12,
          interestOutValue: 1,
          interestOutPeriod: InterestOutPeriod.months,
        ),
      );

      expect(result.payouts, hasLength(12));
      expect(result.payouts.first.date, DateTime(2025, 2, 15));
      expect(result.payouts.last.date, DateTime(2026, 1, 15));
      expect(result.payouts.first.amount, closeTo(12, 0.0001));
      expect(result.totalInterest, closeTo(144, 0.0001));
    });

    test('calculates yearly payouts for dates after the 15th', () {
      final result = service.calculate(
        InterestCalculationInput(
          placedDate: DateTime(2025, 1, 20),
          amount: 10000,
          years: 2,
          interestRate: 6,
          interestOutValue: 1,
          interestOutPeriod: InterestOutPeriod.years,
        ),
      );

      expect(result.payouts, hasLength(2));
      expect(result.payouts.first.date, DateTime(2026, 1, 31));
      expect(result.payouts.last.date, DateTime(2027, 1, 31));
      expect(result.payouts.first.amount, closeTo(600, 0.0001));
      expect(result.totalInterest, closeTo(1200, 0.0001));
    });

    test('rejects payout periods that exceed the investment term', () {
      expect(
        () => service.calculate(
          InterestCalculationInput(
            placedDate: DateTime(2025, 1, 10),
            amount: 5000,
            years: 1,
            interestRate: 5,
            interestOutValue: 2,
            interestOutPeriod: InterestOutPeriod.years,
          ),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message,
            'message',
            'Interest out period is too large for the selected years',
          ),
        ),
      );
    });
  });
}
