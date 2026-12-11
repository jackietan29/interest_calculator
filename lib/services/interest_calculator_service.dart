import '../models/interest_calculation.dart';
import 'interest_rules.dart';

/// Builds the payout schedule for a deposit.
///
/// Interest is **simple and non-compounding**: every whole payout period earns
/// `amount x rate / 12 x periodInMonths`, and the principal is not modelled.
///
/// Money is computed in sen (1/100 MYR) as integers. Each payout is rounded
/// once, and the total is the sum of those rounded payouts, so the schedule
/// shown to the user always adds up to the total shown to the user.
class InterestCalculatorService {
  const InterestCalculatorService();

  InterestCalculationResult calculate(InterestCalculationInput input) {
    final error = InterestRules.validateInput(input);
    if (error != null) {
      throw error;
    }

    final periodInMonths = input.periodInMonths;
    final payoutCount = input.termInMonths ~/ periodInMonths;

    // The term does not always divide into whole periods. Those leftover
    // months earn nothing in this schedule; report them so the UI can say so
    // instead of the interest quietly going missing.
    final uncoveredMonths = input.termInMonths % periodInMonths;

    final amountSen = (input.amount * 100).round();
    // Full precision for the rate maths, rounded once at the end.
    final interestSenPerPeriod =
        (amountSen * (input.interestRate / 100) / 12 * periodInMonths).round();

    final payouts = <InterestPayout>[];
    var totalInterestSen = 0;

    for (var index = 1; index <= payoutCount; index++) {
      final payoutDate = _payoutDate(input.placedDate, periodInMonths * index);
      payouts.add(
        InterestPayout(date: payoutDate, amountSen: interestSenPerPeriod),
      );
      totalInterestSen += interestSenPerPeriod;
    }

    return InterestCalculationResult(
      payouts: List.unmodifiable(payouts),
      totalInterestSen: totalInterestSen,
      uncoveredMonths: uncoveredMonths,
    );
  }

  /// The payout date [monthsAfter] months past the deposit.
  ///
  /// Deposits made on or before the 15th pay on the 15th of the target month;
  /// later deposits pay on its last day. Note that this makes the gap to the
  /// first payout uneven (a deposit on the 1st waits 45 days for its first
  /// month of interest) while every payout is the same amount.
  DateTime _payoutDate(DateTime placedDate, int monthsAfter) {
    // DateTime normalizes an out-of-range month, so month + n rolls the year.
    final targetMonth = DateTime(
      placedDate.year,
      placedDate.month + monthsAfter,
      1,
    );

    if (placedDate.day <= 15) {
      return DateTime(targetMonth.year, targetMonth.month, 15);
    }
    // Day 0 of the next month is the last day of this one, which keeps
    // month lengths and leap years correct.
    return DateTime(targetMonth.year, targetMonth.month + 1, 0);
  }
}
