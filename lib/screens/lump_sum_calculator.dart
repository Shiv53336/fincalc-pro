import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'sip_calculator.dart';

class LumpSumCalculatorScreen extends StatefulWidget {
  const LumpSumCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<LumpSumCalculatorScreen> createState() => _LumpSumCalculatorScreenState();
}

class _LumpSumCalculatorScreenState extends State<LumpSumCalculatorScreen> {
  double _amount = 100000, _rate = 12;
  int _months = 120;

  @override
  Widget build(BuildContext context) {
    final double value = Finance.lumpSum(_amount, _rate, _months);
    final double returns = value - _amount;

    return CalcPage(
      title: 'Lump Sum Calculator',
      results: () => {
        'Invested': formatRupee(_amount),
        'Expected return': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Maturity amount': formatRupee(value),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          barFirst: _amount,
          barSecond: returns,
          stats: [
            Stat('Invested', formatRupee(_amount)),
            Stat('Returns (${(returns / _amount * 100).round()}%)', formatRupee(returns), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Investment amount',
            value: _amount,
            min: 10000,
            max: 10000000,
            step: 1000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _amount = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 1,
            max: 30,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(label: 'Time period', months: _months, maxMonths: 480, onChanged: (v) => setState(() => _months = v)),
        TableCard(title: 'Growth over time', columns: const ['After', 'Returns', 'Value'], rows: [
          for (final m in tableMonths(_months))
            TableRowData([
              formatMonths(m),
              formatRupee(Finance.lumpSum(_amount, _rate, m) - _amount),
              formatRupee(Finance.lumpSum(_amount, _rate, m))
            ]),
        ]),
        const InfoNote('An estimate. Market returns are not fixed, and profit is taxed when you sell.'),
      ],
    );
  }
}
