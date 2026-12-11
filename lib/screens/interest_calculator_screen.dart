import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/interest_calculation.dart';
import '../services/interest_calculator_service.dart';
import '../services/interest_rules.dart';

class InterestCalculatorScreen extends StatefulWidget {
  const InterestCalculatorScreen({super.key});

  @override
  State<InterestCalculatorScreen> createState() =>
      _InterestCalculatorScreenState();
}

class _InterestCalculatorScreenState extends State<InterestCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _yearsController = TextEditingController();
  final _interestRateController = TextEditingController();
  final _interestOutValueController = TextEditingController();
  final _service = const InterestCalculatorService();
  final _myrFormat = NumberFormat.currency(
    locale: 'en_MY',
    symbol: 'MYR ',
    decimalDigits: 2,
  );

  DateTime? _placedDate;
  InterestOutPeriod _interestOutPeriod = InterestOutPeriod.months;
  InterestCalculationResult? _calculationResult;

  List<InterestPayout> get _interestBreakdown =>
      _calculationResult?.payouts ?? const [];

  double get _totalInterestAmount => _calculationResult?.totalInterest ?? 0;

  @override
  void dispose() {
    _amountController.dispose();
    _yearsController.dispose();
    _interestRateController.dispose();
    _interestOutValueController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectDate(FormFieldState<DateTime> field) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _placedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _placedDate = picked;
    });
    field.didChange(picked);
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _amountController.clear();
    _yearsController.clear();
    _interestRateController.clear();
    _interestOutValueController.clear();

    setState(() {
      _placedDate = null;
      _interestOutPeriod = InterestOutPeriod.months;
      _calculationResult = null;
    });
  }

  void _calculateInterest() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _placedDate == null) {
      return;
    }

    // The form validators above already rejected anything unparseable, so
    // these cannot be null; parsing goes through InterestRules so the form and
    // the calculation never disagree about what a number means.
    final input = InterestCalculationInput(
      placedDate: _placedDate!,
      amount: InterestRules.parseDecimal(_amountController.text)!,
      years: InterestRules.parseWholeNumber(_yearsController.text)!,
      interestRate: InterestRules.parseDecimal(_interestRateController.text)!,
      interestOutValue: InterestRules.parseWholeNumber(
        _interestOutValueController.text,
      )!,
      interestOutPeriod: _interestOutPeriod,
    );

    try {
      final result = _service.calculate(input);
      setState(() {
        _calculationResult = result;
      });
    } on InterestInputException catch (error) {
      setState(() {
        _calculationResult = null;
      });
      _showMessage(error.message);
    }
  }

  Widget _buildSummaryTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
            foregroundColor: colorScheme.primary,
            child: Icon(icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodFields(bool isCompact) {
    final input = TextFormField(
      controller: _interestOutValueController,
      decoration: const InputDecoration(
        labelText: 'Interest Out',
        prefixIcon: Icon(Icons.numbers),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
      ],
      validator: InterestRules.validateInterestOutValue,
    );
    final dropdown = DropdownButtonFormField<InterestOutPeriod>(
      initialValue: _interestOutPeriod,
      items: InterestOutPeriod.values
          .map(
            (period) => DropdownMenuItem(
              value: period,
              child: Text(period.label),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value == null) {
          return;
        }
        setState(() {
          _interestOutPeriod = value;
        });
      },
      decoration: const InputDecoration(
        labelText: 'Period',
      ),
    );

    if (isCompact) {
      return Column(
        children: [
          input,
          const SizedBox(height: 16),
          dropdown,
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: 2, child: input),
        const SizedBox(width: 16),
        Expanded(child: dropdown),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, bool isCompact) {
    final calculateButton = ElevatedButton.icon(
      icon: const Icon(Icons.calculate),
      label: const Text('Calculate Interest'),
      onPressed: _calculateInterest,
      style: ElevatedButton.styleFrom(elevation: 2),
    );
    final resetButton = ElevatedButton.icon(
      icon: const Icon(Icons.refresh),
      label: const Text('Reset'),
      onPressed: _resetForm,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
      ),
    );

    if (isCompact) {
      return Column(
        children: [
          SizedBox(width: double.infinity, child: calculateButton),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: resetButton),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: calculateButton),
        const SizedBox(width: 12),
        Expanded(child: resetButton),
      ],
    );
  }

  Widget _buildFormCard(BuildContext context, bool isCompact) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(isCompact ? 18 : 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Investment Details',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter your deposit details to generate the payout schedule.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FormField<DateTime>(
                validator: (value) {
                  if (value == null) {
                    return 'Please select a placed date';
                  }
                  return null;
                },
                builder: (field) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _selectDate(field),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Placed Date',
                        prefixIcon: const Icon(Icons.calendar_today),
                        suffixIcon: const Icon(Icons.edit_calendar),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        errorText: field.errorText,
                        helperText: 'Tap to choose the investment start date',
                      ),
                      child: Text(
                        _placedDate == null
                            ? 'Select Date'
                            : DateFormat('dd/MM/yyyy').format(_placedDate!),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount (MYR)',
                  prefixIcon: const Icon(Icons.attach_money),
                  suffixIcon: _amountController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _amountController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[0-9.,]'),
                  ),
                ],
                validator: InterestRules.validateAmount,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _yearsController,
                decoration: const InputDecoration(
                  labelText: 'Investment Years',
                  prefixIcon: Icon(Icons.calendar_month),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: InterestRules.validateYears,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _interestRateController,
                decoration: const InputDecoration(
                  labelText: 'Interest Rate (%)',
                  prefixIcon: Icon(Icons.percent),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[0-9.,]'),
                  ),
                ],
                validator: InterestRules.validateRate,
              ),
              const SizedBox(height: 16),
              _buildPeriodFields(isCompact),
              const SizedBox(height: 24),
              _buildActionButtons(context, isCompact),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayoutList(BuildContext context) {
    return Column(
      children: _interestBreakdown
          .map(
            (breakdown) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      child: Text(
                        DateFormat('dd').format(breakdown.date),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('dd MMM yyyy').format(breakdown.date),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Scheduled payout',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _myrFormat.format(breakdown.amount),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildPayoutTable(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 30,
        headingRowColor: WidgetStateColor.resolveWith(
          (states) => Theme.of(context).colorScheme.primaryContainer,
        ),
        columns: const [
          DataColumn(label: Text('Payout Date')),
          DataColumn(
            label: Text('Interest Amount (MYR)'),
            numeric: true,
          ),
        ],
        rows: _interestBreakdown
            .map(
              (breakdown) => DataRow(
                cells: [
                  DataCell(
                    Text(
                      DateFormat('dd/MM/yyyy').format(breakdown.date),
                    ),
                  ),
                  DataCell(
                    Text(
                      _myrFormat.format(breakdown.amount),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildResultsCard(BuildContext context, bool isCompact) {
    final result = _calculationResult;
    final firstPayout = _interestBreakdown.isEmpty
        ? '-'
        : DateFormat('dd/MM/yyyy').format(_interestBreakdown.first.date);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isCompact ? 18 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Interest Breakdown',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Review your payout schedule and total projected interest.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: isCompact ? double.infinity : 260,
                  child: _buildSummaryTile(
                    context,
                    icon: Icons.receipt_long,
                    label: 'Payouts',
                    value: '${_interestBreakdown.length}',
                  ),
                ),
                SizedBox(
                  width: isCompact ? double.infinity : 260,
                  child: _buildSummaryTile(
                    context,
                    icon: Icons.event_available,
                    label: 'First payout',
                    value: firstPayout,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (result != null && result.hasUncoveredMonths) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.tertiaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'The term does not divide evenly into payout periods. '
                        'The last ${result.uncoveredMonths} '
                        '${result.uncoveredMonths == 1 ? "month" : "months"} '
                        'fall outside the schedule and earn no interest here.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (isCompact) _buildPayoutList(context) else _buildPayoutTable(context),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Total Interest Amount: ${_myrFormat.format(_totalInterestAmount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 640;
        final isWide = constraints.maxWidth >= 1080;
        final maxContentWidth = isWide ? 1120.0 : 760.0;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Interest Calculator',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Interest Calculator',
                    children: const [
                      Text('Calculate your investment interest with ease.'),
                    ],
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => _resetForm(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(isCompact ? 16 : 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: EdgeInsets.all(isCompact ? 18 : 24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).colorScheme.primaryContainer,
                                Theme.of(context).colorScheme.secondaryContainer,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Plan your payout schedule',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Use the form below to estimate each payout date and the total interest earned.',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (isWide && _interestBreakdown.isNotEmpty)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _buildFormCard(context, isCompact),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 4,
                                child: _buildResultsCard(context, false),
                              ),
                            ],
                          )
                        else ...[
                          _buildFormCard(context, isCompact),
                          if (_interestBreakdown.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildResultsCard(context, isCompact),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
