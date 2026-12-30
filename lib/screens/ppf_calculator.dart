import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class PpfCalculatorScreen extends StatefulWidget {
  const PpfCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<PpfCalculatorScreen> createState() => _PpfCalculatorScreenState();
}

class _PpfCalculatorScreenState extends State<PpfCalculatorScreen> {
  double _yearly = 150000, _rate = 7.1, _years = 15;

  @override
  Widget build(BuildContext context) {
    final int years = _years.round();
    final balances = Finance.yearlyDeposits(_yearly, _rate, depositYears: years, years: years);
    final double value = balances.last, paidIn = _yearly * years;

    return CalcPage(
      title: 'PPF Calculator',
      results: () => {
        'Yearly deposit': formatRupee(_yearly),
        'Interest rate': formatPercent(_rate),
        'Period': formatYears(years),
        'Deposited': formatRupee(paidIn),
        'Maturity amount': formatRupee(value),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          note: 'Interest and maturity are tax-free in both regimes',
          barFirst: paidIn,
          barSecond: value - paidIn,
          stats: [
            Stat('Deposited', formatRupee(paidIn)),
            Stat('Interest earned', formatRupee(value - paidIn), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Yearly deposit',
            value: _yearly,
            min: 500,
            max: 150000,
            step: 500,
            multipleOf: 50,
            multipleReason: 'PPF takes multiples of ₹50.',
            onChanged: (v) => setState(() => _yearly = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 5,
            max: 10,
            step: 0.1,
            typedMin: 0,
            typedMax: 15,
            helper: 'The government sets it every three months. It is 7.1% for October to December 2026.',
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 15,
            max: 50,
            step: 5,
            multipleOf: 5,
            multipleReason: 'PPF runs for 15 years, then in blocks of 5: 15, 20, 25 and so on.',
            onChanged: (v) => setState(() => _years = v)),
        TableCard(title: 'Year by year', columns: const ['Year', 'Deposited', 'Value'], rows: [
          for (int y = 1; y <= years; y++)
            TableRowData(['$y', formatRupee(_yearly * y), formatRupee(balances[y - 1])]),
        ]),
        const InfoNote(
            'PPF is the Public Provident Fund. The money is locked for 15 years, and you can go on in blocks of 5. You can pay in ₹500 to ₹1,50,000 a year. '
            'This assumes one deposit at the start of April each year. '
            'The deposit itself saves tax only in the Old Regime, under section 123 (was 80C).'),
      ],
    );
  }
}
