import '../models/interest_calculation.dart';

class InterestCalculatorService {
  const InterestCalculatorService();

  InterestCalculationResult calculate(InterestCalculationInput input) {
    if (input.amount <= 0) {
      throw ArgumentError('Amount must be greater than 0');
    }
    if (input.years <= 0) {
      throw ArgumentError('Investment years must be greater than 0');
    }
    if (input.interestRate <= 0) {
      throw ArgumentError('Interest rate must be greater than 0');
    }
    if (input.interestOutValue <= 0) {
      throw ArgumentError('Interest out value must be greater than 0');
    }

    final totalMonths = input.years * 12;
    final periodInMonths = input.interestOutPeriod == InterestOutPeriod.months
        ? input.interestOutValue
        : input.interestOutValue * 12;
    final payoutCount = totalMonths ~/ periodInMonths;

    if (payoutCount < 1) {
      throw ArgumentError(
        'Interest out period is too large for the selected years',
      );
    }

    final payouts = <InterestPayout>[];
    var totalInterest = 0.0;

    for (var index = 1; index <= payoutCount; index++) {
      final nextDate = DateTime(
        input.placedDate.year,
        input.placedDate.month + (periodInMonths * index),
        1,
      );
      final payoutDate = input.placedDate.day <= 15
          ? DateTime(nextDate.year, nextDate.month, 15)
          : DateTime(nextDate.year, nextDate.month + 1, 0);
      final interestAmount =
          (input.amount * (input.interestRate / 100) / 12) * periodInMonths;

      payouts.add(InterestPayout(date: payoutDate, amount: interestAmount));
      totalInterest += interestAmount;
    }

    return InterestCalculationResult(
      payouts: List.unmodifiable(payouts),
      totalInterest: totalInterest,
    );
  }
}
