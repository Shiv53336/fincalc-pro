import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class InflationCalculatorScreen extends StatefulWidget {
  const InflationCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<InflationCalculatorScreen> createState() => _InflationCalculatorScreenState();
}

class _InflationCalculatorScreenState extends State<InflationCalculatorScreen> {
  double _cost = 100000, _rate = 6, _years = 10;

  @override
  Widget build(BuildContext context) {
    final int years = _years.round();
    final double later = Finance.inflated(_cost, _rate, years);
    // What the same notes will still buy.
    final double worth = _cost * _cost / later;

    return CalcPage(
      title: 'Inflation Calculator',
      results: () => {
        'Cost today': formatRupee(_cost),
        'Inflation': formatPercent(_rate),
        'Period': formatYears(years),
        'Cost at the end': formatRupee(later),
      },
      children: [
        ResultCard(
          title: 'Cost after ${formatYears(years)}',
          value: formatRupee(later),
          note: 'What costs ${formatRupee(_cost)} today, at ${formatPercent(_rate)} inflation',
          stats: [
            Stat('Extra cost', formatRupee(later - _cost), Tone.bad),
            Stat('${formatRupee(_cost)} will buy what this buys today', formatRupee(worth)),
          ],
        ),
        SliderCard(
            label: 'Cost today',
            value: _cost,
            min: 1000,
            max: 10000000,
            step: 1000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _cost = v)),
        SliderCard(
            label: 'Inflation (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 1,
            max: 15,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 1,
            max: 30,
            typedMax: 50,
            onChanged: (v) => setState(() => _years = v)),
        TableCard(title: 'Cost over time', columns: const ['Year', 'Cost', 'Extra'], strong: 1, rows: [
          for (int y = 1; y <= years; y++)
            if (y <= 10 || y % 5 == 0 || y == years)
              TableRowData(['$y', formatRupee(Finance.inflated(_cost, _rate, y)), formatRupee(Finance.inflated(_cost, _rate, y) - _cost)]),
        ]),
      ],
    );
  }
}
