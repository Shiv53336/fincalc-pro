import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'fd_calculator.dart';

class RdCalculatorScreen extends StatefulWidget {
  const RdCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<RdCalculatorScreen> createState() => _RdCalculatorScreenState();
}

class _RdCalculatorScreenState extends State<RdCalculatorScreen> {
  double _monthly = 5000, _rate = 7;
  int _months = 24;

  @override
  Widget build(BuildContext context) {
    final double value = Finance.recurringDeposit(_monthly, _rate, _months);
    final double paidIn = _monthly * _months;

    return CalcPage(
      title: 'RD Calculator',
      results: () => {
        'Monthly deposit': formatRupee(_monthly),
        'Interest rate': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Interest earned': formatRupee(value - paidIn),
        'Maturity amount': formatRupee(value),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          barFirst: paidIn,
          barSecond: value - paidIn,
          stats: [
            Stat('Deposited', formatRupee(paidIn)),
            Stat('Interest earned', formatRupee(value - paidIn), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Monthly deposit',
            value: _monthly,
            min: 500,
            max: 100000,
            step: 500,
            typedMin: 1,
            typedMax: 10000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 3,
            max: 10,
            step: 0.05,
            typedMin: 0,
            typedMax: 20,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(
            label: 'Time period',
            months: _months,
            minMonths: 6,
            maxMonths: 120,
            stepMonths: 1,
            onChanged: (v) => setState(() => _months = v)),
        TableCard(title: 'Every three months', columns: const ['Month', 'Deposited', 'Value'], rows: [
          for (int m = 3; m < _months + 3; m += 3)
            TableRowData([
              '${m < _months ? m : _months}',
              formatRupee(_monthly * (m < _months ? m : _months)),
              formatRupee(Finance.recurringDeposit(_monthly, _rate, m < _months ? m : _months)),
            ]),
        ]),
        const InfoNote('Interest is added every three months, by the formula banks and the Post Office use. $depositTaxNote'),
      ],
    );
  }
}
