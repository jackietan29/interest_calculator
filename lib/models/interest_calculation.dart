/// How often interest is paid out.
enum InterestOutPeriod { months, years }

extension InterestOutPeriodLabel on InterestOutPeriod {
  String get label {
    switch (this) {
      case InterestOutPeriod.months:
        return 'months';
      case InterestOutPeriod.years:
        return 'years';
    }
  }

  /// Number of months one unit of this period covers.
  int get monthsPerUnit {
    switch (this) {
      case InterestOutPeriod.months:
        return 1;
      case InterestOutPeriod.years:
        return 12;
    }
  }
}

/// A field of the calculator form, so validation errors can name their origin
/// instead of relying on message text.
enum InterestField { placedDate, amount, years, interestRate, interestOutValue }

/// Raised when an [InterestCalculationInput] breaks a rule in
/// `InterestRules`. Carries the offending [field] so the UI can place the
/// message without re-deriving the rule.
class InterestInputException implements Exception {
  const InterestInputException(this.field, this.message);

  final InterestField field;
  final String message;

  @override
  String toString() => 'InterestInputException(${field.name}): $message';
}

class InterestCalculationInput {
  const InterestCalculationInput({
    required this.placedDate,
    required this.amount,
    required this.years,
    required this.interestRate,
    required this.interestOutValue,
    required this.interestOutPeriod,
  });

  final DateTime placedDate;
  final double amount;
  final int years;
  final double interestRate;
  final int interestOutValue;
  final InterestOutPeriod interestOutPeriod;

  /// Months one payout period covers.
  int get periodInMonths => interestOutValue * interestOutPeriod.monthsPerUnit;

  /// Total months of the investment term.
  int get termInMonths => years * 12;
}

class InterestPayout {
  const InterestPayout({required this.date, required this.amountSen});

  final DateTime date;

  /// Payout in sen (1/100 MYR). Money is held as an integer so that the
  /// figures shown to the user are the figures that were added up.
  final int amountSen;

  /// The payout in MYR, exact for display at 2 decimal places.
  double get amount => amountSen / 100;

  @override
  bool operator ==(Object other) =>
      other is InterestPayout &&
      other.date == date &&
      other.amountSen == amountSen;

  @override
  int get hashCode => Object.hash(date, amountSen);

  @override
  String toString() => 'InterestPayout($date, $amountSen sen)';
}

class InterestCalculationResult {
  const InterestCalculationResult({
    required this.payouts,
    required this.totalInterestSen,
    required this.uncoveredMonths,
  });

  final List<InterestPayout> payouts;

  /// Sum of [payouts] in sen. Equal to the sum of the displayed rows by
  /// construction.
  final int totalInterestSen;

  /// Months of the term left over after the last whole payout period.
  ///
  /// The schedule only pays whole periods, so a 12-month term paying every
  /// 5 months leaves 2 uncovered months. Those months earn nothing here; the
  /// value is surfaced so the UI can say so rather than quietly dropping it.
  final int uncoveredMonths;

  double get totalInterest => totalInterestSen / 100;

  bool get hasUncoveredMonths => uncoveredMonths > 0;
}
