import '../models/interest_calculation.dart';

/// The single source of truth for what counts as valid calculator input.
///
/// Both the form fields and [InterestCalculatorService] validate through here,
/// so a rule cannot drift between the message the user sees and the check the
/// calculation actually makes.
class InterestRules {
  const InterestRules._();

  /// Upper bounds exist to keep a typo from building an unusable schedule.
  /// A 100-year monthly term is 1,200 payouts, which the UI can render; the
  /// previous unbounded term let `years: 200000` build 2.4 million payouts and
  /// freeze the app for minutes on the UI isolate.
  static const int maxYears = 100;
  static const double maxAmount = 1000000000000; // 1 trillion MYR
  static const double maxRate = 100; // percent per year
  static const int maxPayouts = 1200;

  // --- Parsing -------------------------------------------------------------

  /// Parses a decimal the user typed, or returns null if it is not an
  /// unambiguous number.
  ///
  /// A comma is accepted *only* as a thousands separator (`1,234.50`). It is
  /// never treated as a decimal separator: blindly stripping commas turned
  /// `1,5` into `15`, a silent tenfold error. Ambiguous input is rejected so
  /// the user is asked rather than guessed at.
  static double? parseDecimal(String? raw) {
    final value = (raw ?? '').trim().replaceAll(' ', '');
    if (value.isEmpty) return null;
    if (!RegExp(r'^[0-9.,]+$').hasMatch(value)) return null;

    // At most one decimal point.
    if (value.indexOf('.') != value.lastIndexOf('.')) return null;

    final integerPart = value.split('.').first;
    if (value.contains(',')) {
      // Commas must form complete groups of three: 1,234 or 1,234,567.
      if (!RegExp(r'^\d{1,3}(,\d{3})+$').hasMatch(integerPart)) return null;
    }

    final parsed = double.tryParse(value.replaceAll(',', ''));
    // Guards NaN and infinity: `<= 0` style checks are false for NaN, so a
    // non-finite value would otherwise pass every range test below.
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  /// Parses a whole number the user typed, or null if it is not one.
  static int? parseWholeNumber(String? raw) {
    final value = (raw ?? '').trim().replaceAll(' ', '').replaceAll(',', '');
    if (value.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(value)) return null;
    return int.tryParse(value);
  }

  // --- Field validation ----------------------------------------------------

  static String? validateAmount(String? raw) {
    if ((raw ?? '').trim().isEmpty) return 'Please enter an amount';
    final parsed = parseDecimal(raw);
    if (parsed == null) {
      return 'Enter a valid amount, using . for decimals';
    }
    if (parsed <= 0) return 'Amount must be greater than 0';
    if (parsed > maxAmount) {
      return 'Amount must be ${_compactMyr(maxAmount)} or less';
    }
    return null;
  }

  static String? validateYears(String? raw) {
    if ((raw ?? '').trim().isEmpty) return 'Please enter number of years';
    final parsed = parseWholeNumber(raw);
    if (parsed == null) return 'Please enter a whole number';
    if (parsed <= 0) return 'Years must be greater than 0';
    if (parsed > maxYears) return 'Years must be $maxYears or less';
    return null;
  }

  static String? validateRate(String? raw) {
    if ((raw ?? '').trim().isEmpty) return 'Please enter interest rate';
    final parsed = parseDecimal(raw);
    if (parsed == null) {
      return 'Enter a valid interest rate, using . for decimals';
    }
    if (parsed <= 0) return 'Interest rate must be greater than 0';
    if (parsed > maxRate) return 'Interest rate must be $maxRate% or less';
    return null;
  }

  static String? validateInterestOutValue(String? raw) {
    if ((raw ?? '').trim().isEmpty) return 'Please enter value';
    final parsed = parseWholeNumber(raw);
    if (parsed == null) return 'Please enter a whole number';
    if (parsed <= 0) return 'Value must be greater than 0';
    return null;
  }

  // --- Whole-input validation ----------------------------------------------

  /// Checks a fully assembled input, including the rules that need more than
  /// one field. Returns null when the input is usable.
  static InterestInputException? validateInput(InterestCalculationInput input) {
    if (!input.amount.isFinite || input.amount <= 0) {
      return const InterestInputException(
        InterestField.amount,
        'Amount must be greater than 0',
      );
    }
    if (input.amount > maxAmount) {
      return InterestInputException(
        InterestField.amount,
        'Amount must be ${_compactMyr(maxAmount)} or less',
      );
    }
    if (input.years <= 0) {
      return const InterestInputException(
        InterestField.years,
        'Investment years must be greater than 0',
      );
    }
    if (input.years > maxYears) {
      return InterestInputException(
        InterestField.years,
        'Investment years must be $maxYears or less',
      );
    }
    if (!input.interestRate.isFinite || input.interestRate <= 0) {
      return const InterestInputException(
        InterestField.interestRate,
        'Interest rate must be greater than 0',
      );
    }
    if (input.interestRate > maxRate) {
      return InterestInputException(
        InterestField.interestRate,
        'Interest rate must be $maxRate% or less',
      );
    }
    if (input.interestOutValue <= 0) {
      return const InterestInputException(
        InterestField.interestOutValue,
        'Interest out value must be greater than 0',
      );
    }
    if (input.periodInMonths > input.termInMonths) {
      return const InterestInputException(
        InterestField.interestOutValue,
        'Interest out period is too large for the selected years',
      );
    }
    if (input.termInMonths ~/ input.periodInMonths > maxPayouts) {
      return InterestInputException(
        InterestField.interestOutValue,
        'That schedule would have more than $maxPayouts payouts',
      );
    }
    return null;
  }

  static String _compactMyr(double value) =>
      'MYR ${value.toStringAsFixed(0)}';
}
