import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class EpfCalculatorScreen extends StatefulWidget {
  const EpfCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<EpfCalculatorScreen> createState() => _EpfCalculatorScreenState();
}

class _EpfCalculatorScreenState extends State<EpfCalculatorScreen> {
  double _basic = 30000, _rate = 8.25, _age = 28, _retire = 58, _opening = 0;
  bool _pension = true;

  @override
  Widget build(BuildContext context) {
    final int years = (_retire - _age).round();
    final double own = (_basic * 0.12).roundToDouble();
    final double pension = Finance.pensionShare(_basic, hasPension: _pension);
    final double employer = own - pension;
    final double monthly = own + employer;
    final double balance = Finance.providentFund(monthly: monthly, rate: _rate, years: years, opening: _opening);
    final double paidIn = monthly * 12 * years;

    return CalcPage(
      title: 'EPF Calculator',
      results: () => {
        'Monthly basic + DA': formatRupee(_basic),
        'Balance today': formatRupee(_opening),
        'Interest rate': formatPercent(_rate),
        'Current age': formatYears(_age),
        'Retirement age': formatYears(_retire),
        'Pension scheme (EPS)': _pension ? 'Yes' : 'No',
        'Into PF a month': formatRupee(monthly),
        'Balance at retirement': formatRupee(balance),
      },
      children: [
        ResultCard(
          title: 'EPF balance at ${_retire.round()}',
          value: formatRupee(balance),
          stats: [
            if (_opening > 0) Stat('Balance today', formatRupee(_opening)),
            Stat('You and employer', formatRupee(paidIn)),
            Stat('Interest', formatRupee(balance - paidIn - _opening), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Monthly basic + DA',
            value: _basic,
            min: 5000,
            max: 200000,
            step: 1000,
            typedMin: 1,
            typedMax: 10000000,
            onChanged: (v) => setState(() => _basic = v)),
        SliderCard(
            label: 'EPF balance today',
            value: _opening,
            min: 0,
            max: 5000000,
            step: 10000,
            typedMax: 1000000000,
            onChanged: (v) => setState(() => _opening = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 5,
            max: 12,
            step: 0.05,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Current age',
            kind: SliderKind.age,
            value: _age,
            min: 18,
            max: 59,
            onChanged: (v) => setState(() {
                  _age = v;
                  _retire = max(_retire, v + 1);
                })),
        // At 59 only 60 is left, so there is nothing to choose.
        if (_age < 59)
          SliderCard(
              label: 'Retirement age',
              kind: SliderKind.age,
              value: _retire,
              min: _age + 1,
              max: 60,
              onChanged: (v) => setState(() => _retire = v)),
        SwitchRow(
            label: 'Part of it goes to the pension scheme (EPS)',
            note: 'Turn this off if your payslip or passbook shows no EPS. That is common for people who joined on pay above the limit.',
            value: _pension,
            onChanged: (v) => setState(() => _pension = v)),
        DetailCard(title: 'Each month', children: [
          DetailRow(label: 'From you', note: '12%', value: formatRupee(own)),
          DetailRow(label: 'From your employer, into PF', value: formatRupee(employer)),
          DetailRow(label: 'From your employer, into the pension scheme (EPS)', value: formatRupee(pension)),
          const Divider(),
          DetailRow(label: 'Into your PF', value: formatRupee(monthly), isBold: true),
        ]),
        if (own * 12 > 250000)
          InfoNote(
              'You put in ${formatRupee(own * 12)} a year. Interest on the part above ₹2,50,000 is taxed every year, and the balance here doesn’t take that tax off.',
              tone: Tone.warn),
        const InfoNote(
            'EPF is the Employees’ Provident Fund. You and your employer each pay 12% of basic pay and DA. '
            '8.33% of pay up to ₹25,000 a month goes from the employer’s share into the Employees’ Pension Scheme (EPS). '
            'That limit was ₹15,000 until 17 September 2026. '
            'Interest is worked out every month and added once a year. The latest declared rate is 8.25%, for 2025-26. '
            'Money taken out after 5 years of service is tax-free.'),
      ],
    );
  }
}
