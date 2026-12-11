import 'package:flutter_test/flutter_test.dart';
import 'package:interest_calculator/models/interest_calculation.dart';
import 'package:interest_calculator/services/interest_calculator_service.dart';
import 'package:interest_calculator/services/interest_rules.dart';

void main() {
  const service = InterestCalculatorService();

  InterestCalculationInput input({
    DateTime? placedDate,
    double amount = 1200,
    int years = 1,
    double interestRate = 12,
    int interestOutValue = 1,
    InterestOutPeriod interestOutPeriod = InterestOutPeriod.months,
  }) {
    return InterestCalculationInput(
      placedDate: placedDate ?? DateTime(2025, 1, 10),
      amount: amount,
      years: years,
      interestRate: interestRate,
      interestOutValue: interestOutValue,
      interestOutPeriod: interestOutPeriod,
    );
  }

  group('schedule', () {
    test('pays monthly on the 15th when placed on or before the 15th', () {
      final result = service.calculate(input(placedDate: DateTime(2025, 1, 10)));

      expect(result.payouts, hasLength(12));
      expect(result.payouts.first.date, DateTime(2025, 2, 15));
      expect(result.payouts.last.date, DateTime(2026, 1, 15));
      expect(result.payouts.first.amount, 12);
      expect(result.totalInterest, 144);
      expect(result.uncoveredMonths, 0);
    });

    test('pays on the last day of the month when placed after the 15th', () {
      final result = service.calculate(
        input(
          placedDate: DateTime(2025, 1, 20),
          amount: 10000,
          years: 2,
          interestRate: 6,
          interestOutPeriod: InterestOutPeriod.years,
        ),
      );

      expect(result.payouts, hasLength(2));
      expect(result.payouts.first.date, DateTime(2026, 1, 31));
      expect(result.payouts.last.date, DateTime(2027, 1, 31));
      expect(result.payouts.first.amount, 600);
      expect(result.totalInterest, 1200);
    });

    test('lands on the right last day across short and leap months', () {
      final result = service.calculate(
        input(placedDate: DateTime(2024, 1, 31), years: 1),
      );

      // 2024 is a leap year, so February has 29 days.
      expect(result.payouts[0].date, DateTime(2024, 2, 29));
      expect(result.payouts[1].date, DateTime(2024, 3, 31));
      expect(result.payouts[2].date, DateTime(2024, 4, 30));
    });
  });

  group('money', () {
    // Defect: payouts were unrounded doubles while the total summed the
    // unrounded values, so 12 rows displayed as 4.17 sat under a 50.00 total.
    test('total is exactly the sum of the rounded payouts', () {
      final result = service.calculate(
        input(amount: 1000, years: 1, interestRate: 5),
      );

      expect(result.payouts.first.amountSen, 417);
      expect(
        result.totalInterestSen,
        result.payouts.fold<int>(0, (sum, p) => sum + p.amountSen),
      );
      expect(result.totalInterestSen, 417 * 12);
      expect(result.totalInterest, 50.04);
    });

    test('holds money as integer sen, free of binary rounding drift', () {
      final result = service.calculate(
        input(amount: 0.1, years: 1, interestRate: 12, interestOutValue: 1),
      );

      // 0.1 * 12% / 12 = 0.001 MYR -> 0.1 sen -> rounds to 0.
      expect(result.payouts.first.amountSen, 0);
      expect(result.totalInterestSen, 0);
    });
  });

  group('uncovered months', () {
    // Defect: `~/` silently dropped the remainder, so a 12-month term paying
    // every 5 months lost 2 months of interest with no indication.
    test('reports months the schedule does not cover', () {
      final result = service.calculate(
        input(amount: 12000, years: 1, interestRate: 12, interestOutValue: 5),
      );

      expect(result.payouts, hasLength(2));
      expect(result.uncoveredMonths, 2);
      expect(result.hasUncoveredMonths, isTrue);
      expect(result.totalInterest, 1200);
    });

    test('reports none when the term divides evenly', () {
      final result = service.calculate(input(years: 1, interestOutValue: 3));

      expect(result.payouts, hasLength(4));
      expect(result.uncoveredMonths, 0);
      expect(result.hasUncoveredMonths, isFalse);
    });
  });

  group('input guards', () {
    test('rejects a payout period longer than the term', () {
      expect(
        () => service.calculate(
          input(years: 1, interestOutValue: 2,
              interestOutPeriod: InterestOutPeriod.years),
        ),
        throwsA(
          isA<InterestInputException>()
              .having((e) => e.field, 'field', InterestField.interestOutValue)
              .having((e) => e.message, 'message',
                  'Interest out period is too large for the selected years'),
        ),
      );
    });

    // Defect: every comparison with NaN is false, so `amount <= 0` let NaN
    // through and the whole schedule came back NaN.
    test('rejects a non-finite amount', () {
      for (final bad in [double.nan, double.infinity]) {
        expect(
          () => service.calculate(input(amount: bad)),
          throwsA(isA<InterestInputException>()
              .having((e) => e.field, 'field', InterestField.amount)),
          reason: 'amount $bad should be rejected',
        );
      }
    });

    test('rejects a non-finite rate', () {
      expect(
        () => service.calculate(input(interestRate: double.nan)),
        throwsA(isA<InterestInputException>()
            .having((e) => e.field, 'field', InterestField.interestRate)),
      );
    });

    // Defect: the term was unbounded, and `years: 200000` built 2.4 million
    // payouts in ~157s on the UI isolate.
    test('rejects a term beyond the supported maximum', () {
      expect(
        () => service.calculate(input(years: InterestRules.maxYears + 1)),
        throwsA(isA<InterestInputException>()
            .having((e) => e.field, 'field', InterestField.years)),
      );
    });

    test('builds the largest allowed schedule quickly', () {
      final stopwatch = Stopwatch()..start();
      final result = service.calculate(
        input(years: InterestRules.maxYears, interestOutValue: 1),
      );
      stopwatch.stop();

      expect(result.payouts, hasLength(InterestRules.maxYears * 12));
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });

    test('rejects a rate above the maximum', () {
      expect(
        () => service.calculate(input(interestRate: InterestRules.maxRate + 1)),
        throwsA(isA<InterestInputException>()
            .having((e) => e.field, 'field', InterestField.interestRate)),
      );
    });

    test('rejects a zero or negative amount', () {
      expect(
        () => service.calculate(input(amount: 0)),
        throwsA(isA<InterestInputException>()),
      );
      expect(
        () => service.calculate(input(amount: -1)),
        throwsA(isA<InterestInputException>()),
      );
    });
  });
}
