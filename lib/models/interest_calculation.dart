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
}

class InterestPayout {
  const InterestPayout({
    required this.date,
    required this.amount,
  });

  final DateTime date;
  final double amount;
}

class InterestCalculationResult {
  const InterestCalculationResult({
    required this.payouts,
    required this.totalInterest,
  });

  final List<InterestPayout> payouts;
  final double totalInterest;
}
