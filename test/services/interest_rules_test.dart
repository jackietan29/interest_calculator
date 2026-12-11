import 'package:flutter_test/flutter_test.dart';
import 'package:interest_calculator/services/interest_rules.dart';

void main() {
  group('parseDecimal', () {
    test('accepts plain and grouped numbers', () {
      expect(InterestRules.parseDecimal('1000'), 1000);
      expect(InterestRules.parseDecimal('1000.50'), 1000.50);
      expect(InterestRules.parseDecimal('1,000'), 1000);
      expect(InterestRules.parseDecimal('1,234,567.89'), 1234567.89);
      expect(InterestRules.parseDecimal('  1,000.25  '), 1000.25);
    });

    // Defect: commas were stripped unconditionally, so "1,5" became 15 -- a
    // silent tenfold error for anyone using a decimal comma.
    test('rejects a comma used as a decimal separator', () {
      expect(InterestRules.parseDecimal('1,5'), isNull);
      expect(InterestRules.parseDecimal('0,5'), isNull);
      expect(InterestRules.parseDecimal('12,34'), isNull);
    });

    test('rejects malformed thousands groups', () {
      expect(InterestRules.parseDecimal('1,00'), isNull);
      expect(InterestRules.parseDecimal('1,0000'), isNull);
      expect(InterestRules.parseDecimal(',100'), isNull);
    });

    test('rejects more than one decimal point', () {
      expect(InterestRules.parseDecimal('1.2.3'), isNull);
    });

    test('rejects empty and non-numeric input', () {
      expect(InterestRules.parseDecimal(''), isNull);
      expect(InterestRules.parseDecimal(null), isNull);
      expect(InterestRules.parseDecimal('abc'), isNull);
      expect(InterestRules.parseDecimal('1e5'), isNull);
      expect(InterestRules.parseDecimal('-5'), isNull);
    });

    test('rejects non-finite literals', () {
      expect(InterestRules.parseDecimal('NaN'), isNull);
      expect(InterestRules.parseDecimal('Infinity'), isNull);
    });
  });

  group('parseWholeNumber', () {
    test('accepts digits and grouped digits', () {
      expect(InterestRules.parseWholeNumber('12'), 12);
      expect(InterestRules.parseWholeNumber('1,200'), 1200);
    });

    test('rejects decimals and junk', () {
      expect(InterestRules.parseWholeNumber('1.5'), isNull);
      expect(InterestRules.parseWholeNumber(''), isNull);
      expect(InterestRules.parseWholeNumber('abc'), isNull);
    });
  });

  group('field validation', () {
    test('amount', () {
      expect(InterestRules.validateAmount(''), 'Please enter an amount');
      expect(InterestRules.validateAmount('0'),
          'Amount must be greater than 0');
      expect(InterestRules.validateAmount('1,5'),
          'Enter a valid amount, using . for decimals');
      expect(InterestRules.validateAmount('1000'), isNull);
    });

    test('years is bounded', () {
      expect(InterestRules.validateYears(''), 'Please enter number of years');
      expect(
        InterestRules.validateYears('200000'),
        'Years must be ${InterestRules.maxYears} or less',
      );
      expect(InterestRules.validateYears('5'), isNull);
    });

    test('rate is bounded', () {
      expect(InterestRules.validateRate(''), 'Please enter interest rate');
      expect(
        InterestRules.validateRate('101'),
        'Interest rate must be ${InterestRules.maxRate}% or less',
      );
      expect(InterestRules.validateRate('5.5'), isNull);
    });

    test('interest out value', () {
      expect(InterestRules.validateInterestOutValue(''), 'Please enter value');
      expect(InterestRules.validateInterestOutValue('0'),
          'Value must be greater than 0');
      expect(InterestRules.validateInterestOutValue('3'), isNull);
    });
  });
}
