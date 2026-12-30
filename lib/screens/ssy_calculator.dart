import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class SsyCalculatorScreen extends StatefulWidget {
  const SsyCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<SsyCalculatorScreen> createState() => _SsyCalculatorScreenState();
}

class _SsyCalculatorScreenState extends State<SsyCalculatorScreen> {
  double _age = 0, _yearly = 50000, _rate = 8.2;

  @override
  Widget build(BuildContext context) {
    final int age = _age.round();
    final balances =
        Finance.yearlyDeposits(_yearly, _rate, depositYears: Finance.ssyDepositYears, years: Finance.ssyYears);
    final double value = balances.last, paidIn = _yearly * Finance.ssyDepositYears;

    return CalcPage(
      title: 'SSY Calculator',
      results: () => {
        'Her age at opening': formatYears(age),
        'Yearly deposit': formatRupee(_yearly),
        'Interest rate': formatPercent(_rate),
        'Deposited': formatRupee(paidIn),
        'Maturity amount': formatRupee(value),
        'Her age then': formatYears(age + Finance.ssyYears),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          note: '21 years after opening, when she is ${age + Finance.ssyYears}',
          barFirst: paidIn,
          barSecond: value - paidIn,
          stats: [
            Stat('Deposited in 15 years', formatRupee(paidIn)),
            Stat('Interest earned', formatRupee(value - paidIn), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Her age when you open it',
            kind: SliderKind.age,
            value: _age,
            min: 0,
            max: 9,
            format: (v) => v == 0 ? 'Below 1' : formatYears(v),
            helper: 'An account can be opened only until she turns 10.',
            onChanged: (v) => setState(() => _age = v)),
        SliderCard(
            label: 'Yearly deposit',
            value: _yearly,
            min: 250,
            max: 150000,
            step: 500,
            multipleOf: 50,
            multipleReason: 'The scheme takes multiples of ₹50, from ₹250.',
            onChanged: (v) => setState(() => _yearly = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 6,
            max: 10,
            step: 0.1,
            typedMin: 0,
            typedMax: 15,
            helper: 'The government sets it every three months. It is 8.2% for October to December 2026.',
            onChanged: (v) => setState(() => _rate = v)),
        TableCard(title: 'Year by year', columns: const ['Her age', 'Deposited', 'Value'], rows: [
          for (int y = 1; y <= Finance.ssyYears; y++)
            TableRowData([
              '${age + y}',
              formatRupee(_yearly * (y < Finance.ssyDepositYears ? y : Finance.ssyDepositYears)),
              formatRupee(balances[y - 1]),
            ]),
        ]),
        const InfoNote(
            'SSY is Sukanya Samriddhi Yojana, a government savings scheme for a daughter. You pay in for 15 years, and the account matures 21 years after it was opened. '
            'Interest and maturity are tax-free in both regimes. The deposit itself saves tax only in the Old Regime, under section 123 (was 80C).'),
      ],
    );
  }
}
