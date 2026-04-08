import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class InterestCalculatorScreen extends StatefulWidget {
  @override
  _InterestCalculatorScreenState createState() => _InterestCalculatorScreenState();
}

class _InterestCalculatorScreenState extends State<InterestCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  
  DateTime? _placedDate;
  double? _amount;
  int? _years;
  double? _interestRate;
  String _interestOutPeriod = 'months';
  int? _interestOutValue;

  List<Map<String, dynamic>> _interestBreakdown = [];
  double _totalInterestAmount = 0.0;
  final TextEditingController _amountController = TextEditingController();
  final _myrFormat = NumberFormat.currency(locale: 'en_MY', symbol: 'MYR ', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_formatAmountInput);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _formatAmountInput() {
    String text = _amountController.text.replaceAll(',', '');
    if (text.isEmpty) return;
    double? value = double.tryParse(text);
    if (value == null) return;
    String newText = NumberFormat('#,##0', 'en_MY').format(value);
    if (_amountController.text != newText) {
      _amountController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _placedDate) {
      setState(() {
        _placedDate = picked;
      });
    }
  }

  void _calculateInterest() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      if (_placedDate == null || _amount == null || _years == null || _interestRate == null || _interestOutValue == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill in all fields')),
        );
        return;
      }
      if (_years! <= 0 || _interestOutValue! <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Years and Interest Out must be greater than 0')),
        );
        return;
      }
      _interestBreakdown.clear();
      _totalInterestAmount = 0.0;

      int totalMonths = _years! * 12;
      int period = _interestOutPeriod == 'months' ? _interestOutValue! : _interestOutValue! * 12;
      int numPayouts = (totalMonths / period).floor();
      if (numPayouts < 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interest Out period is too large for the selected years')),
        );
        setState(() {});
        return;
      }
      DateTime payoutDate = _placedDate!;

      for (int i = 1; i <= numPayouts; i++) {
        int addMonths = period * i;
        DateTime nextDate = DateTime(payoutDate.year, payoutDate.month + addMonths, 1);
        DateTime interestDate;
        if (_placedDate!.day <= 15) {
          interestDate = DateTime(nextDate.year, nextDate.month, 15);
        } else {
          interestDate = DateTime(nextDate.year, nextDate.month + 1, 0);
        }
        double interestAmount = (_amount! * (_interestRate! / 100) / 12) * period;
        _interestBreakdown.add({
          'date': interestDate,
          'amount': interestAmount
        });
        _totalInterestAmount += interestAmount;
      }
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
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
                applicationVersion: '1.0.0',
                children: [
                  const Text('Calculate your investment interest with ease.'),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Reset the form
            _formKey.currentState?.reset();
            setState(() {
              _placedDate = null;
              _interestBreakdown.clear();
              _totalInterestAmount = 0.0;
              _amountController.clear();
            });
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Investment Details',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          
                          // Placed Date Input with Android-style date picker
                          InkWell(
                            onTap: () => _selectDate(context),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Placed Date',
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                _placedDate == null
                                    ? 'Select Date'
                                    : DateFormat('dd/MM/yyyy').format(_placedDate!),
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Amount Input with clear button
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
                            keyboardType: TextInputType.number,
                            validator: (value) => value == null || value.isEmpty 
                                ? 'Please enter an amount' 
                                : null,
                            onChanged: (_) => setState(() {}),
                            onSaved: (value) {
                              _amount = double.parse(_amountController.text.replaceAll(',', ''));
                            },
                          ),
                          const SizedBox(height: 16),

                          // Years Input
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Investment Years',
                              prefixIcon: Icon(Icons.calendar_month),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => value == null || value.isEmpty 
                                ? 'Please enter number of years' 
                                : null,
                            onSaved: (value) => _years = int.parse(value!),
                          ),
                          const SizedBox(height: 16),

                          // Interest Rate Input
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Interest Rate (%)',
                              prefixIcon: Icon(Icons.percent),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => value == null || value.isEmpty 
                                ? 'Please enter interest rate' 
                                : null,
                            onSaved: (value) => _interestRate = double.parse(value!),
                          ),
                          const SizedBox(height: 16),

                          // Interest Out Row
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'Interest Out',
                                    prefixIcon: Icon(Icons.numbers),
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) => value == null || value.isEmpty 
                                      ? 'Please enter value' 
                                      : null,
                                  onSaved: (value) => _interestOutValue = int.parse(value!),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 1,
                                child: DropdownButtonFormField<String>(
                                  value: _interestOutPeriod,
                                  items: ['months', 'years']
                                      .map((period) => DropdownMenuItem(
                                            value: period,
                                            child: Text(period),
                                          ))
                                      .toList(),
                                  onChanged: (value) => setState(() => _interestOutPeriod = value!),
                                  decoration: const InputDecoration(
                                    labelText: 'Period',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Calculate Button with Android-style elevation
                          ElevatedButton.icon(
                            icon: const Icon(Icons.calculate),
                            label: const Text('Calculate Interest'),
                            onPressed: _calculateInterest,
                            style: ElevatedButton.styleFrom(
                              elevation: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reset'),
                            onPressed: () {
                              _formKey.currentState?.reset();
                              setState(() {
                                _placedDate = null;
                                _interestBreakdown.clear();
                                _totalInterestAmount = 0.0;
                                _amountController.clear();
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              elevation: 2,
                              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                              foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Results Section
                if (_interestBreakdown.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Interest Breakdown',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          // Table section
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: DataTable(
                              columnSpacing: 30,
                              headingRowColor: MaterialStateColor.resolveWith((states) => Theme.of(context).colorScheme.primaryContainer),
                              columns: const [
                                DataColumn(
                                  label: Text('Payout Date'),
                                  numeric: false,
                                ),
                                DataColumn(
                                  label: Text('Interest Amount (MYR)'),
                                  numeric: true,
                                ),
                              ],
                              rows: _interestBreakdown.map((breakdown) => DataRow(
                                cells: [
                                  DataCell(Text(
                                    DateFormat('dd/MM/yyyy').format(breakdown['date']),
                                  )),
                                  DataCell(Text(
                                    _myrFormat.format(breakdown['amount']),
                                    style: TextStyle(color: Theme.of(context).colorScheme.primary),
                                  )),
                                ],
                              )).toList(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Card(
                            color: Theme.of(context).colorScheme.secondaryContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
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
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
