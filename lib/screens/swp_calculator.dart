import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class SwpCalculatorScreen extends StatefulWidget {
  const SwpCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<SwpCalculatorScreen> createState() => _SwpCalculatorScreenState();
}

class _SwpCalculatorScreenState extends State<SwpCalculatorScreen> {
  double _corpus = 5000000, _monthly = 25000, _rate = 8, _years = 15;

  @override
  Widget build(BuildContext context) {
    final r = SwpResult.of(corpus: _corpus, monthly: _monthly, rate: _rate, years: _years.round());

    return CalcPage(
      title: 'SWP Calculator',
      results: () => {
        'Savings at the start': formatRupee(_corpus),
        'Taken out a month': formatRupee(_monthly),
        'Expected return': formatPercent(_rate),
        'Period': formatYears(_years),
        'Money lasts': r.runsOut ? formatMonths(r.months) : 'The whole period',
        'Left at the end': formatRupee(r.balance),
      },
      children: [
        ResultCard(
          title: r.runsOut ? 'Your money lasts' : 'Left after ${formatYears(_years)}',
          value: r.runsOut ? formatMonths(r.months) : formatRupee(r.balance),
          warning: r.runsOut && r.months < _years * 12
              ? 'It runs out before the ${formatYears(_years)} you chose.'
              : null,
          stats: [Stat('Taken out', formatRupee(r.withdrawn)), Stat('Earned', formatRupee(r.earned), Tone.good)],
        ),
        SliderCard(
            label: 'Savings at the start',
            value: _corpus,
            min: 100000,
            max: 50000000,
            step: 50000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _corpus = v)),
        SliderCard(
            label: 'Monthly withdrawal',
            value: _monthly,
            min: 1000,
            max: 500000,
            step: 500,
            typedMin: 1,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 3,
            max: 15,
            step: 0.1,
            typedMin: 0,
            typedMax: 30,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 1,
            max: 40,
            onChanged: (v) => setState(() => _years = v)),
        TableCard(title: 'Year by year', columns: const ['Year', 'Taken out', 'Left'], rows: [
          for (final y in r.years)
            TableRowData(['${y.year}', formatRupee(y.withdrawn), y.balance == 0 ? 'Nothing' : formatRupee(y.balance)]),
        ]),
        const InfoNote(
            'SWP is a systematic withdrawal plan: a fixed amount taken out of a mutual fund every month. '
            'This assumes the same return every month, which markets don’t give. '
            'Each withdrawal is part profit, and that profit is taxed. This doesn’t take the tax off.'),
      ],
    );
  }
}
