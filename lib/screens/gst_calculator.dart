import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class GstCalculatorScreen extends StatefulWidget {
  const GstCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<GstCalculatorScreen> createState() => _GstCalculatorScreenState();
}

class _GstCalculatorScreenState extends State<GstCalculatorScreen> {
  final _amount = TextEditingController(text: '10,000');
  bool _includes = false, _sameState = true;

  // 12% and 28% were dropped in September 2025. 3% is for gold and jewellery.
  static const List<double> _rates = [3, 5, 18, 40];
  int _choice = 2;
  double _other = 0.25;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double amount = AmountField.valueOf(_amount, paise: true);
    final double rate = _choice < _rates.length ? _rates[_choice] : _other;
    final bill = GstBill.of(amount, rate, includesTax: _includes, split: _sameState);
    final String half = formatPercentExact(rate / 2);

    return CalcPage(
      title: 'GST Calculator',
      results: amount <= 0
          ? null
          : () => {
                'Before GST': formatRupeePaise(bill.base),
                'GST rate': formatPercent(rate),
                'Buyer and seller': _sameState ? 'Same state' : 'Different states',
                'GST': formatRupeePaise(bill.tax),
                'Total': formatRupeePaise(bill.total),
              },
      children: [
        ChoiceBar(
            labels: const ['Add GST', 'GST is included'],
            selected: _includes ? 1 : 0,
            onChanged: (i) => setState(() => _includes = i == 1)),
        AmountField(
            controller: _amount,
            paise: true,
            label: _includes ? 'Amount with GST' : 'Amount before GST',
            hint: '10,000',
            onChanged: (_) => setState(() {})),
        ChoiceBar(
            title: 'GST rate',
            labels: [for (final r in _rates) formatPercent(r), 'Other'],
            selected: _choice,
            onChanged: (i) => setState(() => _choice = i)),
        if (_choice == _rates.length)
          SliderCard(
              label: 'Other rate',
              kind: SliderKind.percent,
              value: _other,
              min: 0,
              max: 50,
              step: 0.25,
              typedMax: 100,
              helper: 'Rough diamonds are at 0.25%.',
              onChanged: (v) => setState(() => _other = v)),
        ChoiceBar(
            title: 'Buyer and seller are',
            labels: const ['In the same state', 'In different states'],
            selected: _sameState ? 0 : 1,
            onChanged: (i) => setState(() => _sameState = i == 0)),
        if (amount > 0) ...[
          ResultCard(
            title: _includes ? 'Before GST' : 'Total with GST',
            value: formatRupeePaise(_includes ? bill.base : bill.total),
            note: 'GST at ${formatPercent(rate)}: ${formatRupeePaise(bill.tax)}',
          ),
          DetailCard(title: 'On the bill', children: [
            DetailRow(label: 'Before GST', value: formatRupeePaise(bill.base)),
            if (_sameState) ...[
              DetailRow(label: 'CGST, for the centre', note: half, value: formatRupeePaise(bill.half)),
              DetailRow(label: 'SGST, for the state', note: half, value: formatRupeePaise(bill.half)),
            ] else
              DetailRow(label: 'IGST, between states', note: formatPercent(rate), value: formatRupeePaise(bill.tax)),
            const Divider(),
            DetailRow(label: 'Total', value: formatRupeePaise(bill.total), isBold: true),
          ]),
        ],
      ],
    );
  }

  /// Half of 0.25% is 0.125%, which needs a third decimal.
  static String formatPercentExact(double v) =>
      (v * 100 - (v * 100).round()).abs() < 1e-9 ? formatPercent(v) : '${v.toStringAsFixed(3)}%';
}
