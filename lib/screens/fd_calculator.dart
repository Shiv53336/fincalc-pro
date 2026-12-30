import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

/// Shown wherever bank interest is worked out.
const String depositTaxNote =
    'Interest is taxed every year at your slab rate, and this doesn’t take that tax off. '
    'A bank takes some of it first (TDS) once its interest to you passes ₹50,000 a year, or ₹1,00,000 if you are 60 or over (section 393).';

class FdCalculatorScreen extends StatefulWidget {
  const FdCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<FdCalculatorScreen> createState() => _FdCalculatorScreenState();
}

class _FdCalculatorScreenState extends State<FdCalculatorScreen> {
  double _amount = 500000, _rate = 7;
  int _months = 60;

  @override
  Widget build(BuildContext context) {
    final double value = Finance.fixedDeposit(_amount, _rate, _months);

    return CalcPage(
      title: 'FD Calculator',
      results: () => {
        'Deposit': formatRupee(_amount),
        'Interest rate': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Interest earned': formatRupee(value - _amount),
        'Maturity amount': formatRupee(value),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          barFirst: _amount,
          barSecond: value - _amount,
          stats: [
            Stat('Deposited', formatRupee(_amount)),
            Stat('Interest earned', formatRupee(value - _amount), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Deposit amount',
            value: _amount,
            min: 10000,
            max: 10000000,
            step: 1000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _amount = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 2,
            max: 15,
            step: 0.05,
            typedMin: 0,
            typedMax: 20,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(
            label: 'Time period',
            months: _months,
            maxMonths: 240,
            helper: 'Tap the period to type months, such as 1 year 6 months.',
            onChanged: (v) => setState(() => _months = v)),
        const InfoNote('Interest is added every three months, as most banks do. $depositTaxNote'),
      ],
    );
  }
}
