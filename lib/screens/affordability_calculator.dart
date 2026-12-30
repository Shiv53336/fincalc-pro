import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class AffordabilityCalculatorScreen extends StatefulWidget {
  const AffordabilityCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<AffordabilityCalculatorScreen> createState() => _AffordabilityCalculatorScreenState();
}

class _AffordabilityCalculatorScreenState extends State<AffordabilityCalculatorScreen> {
  double _salary = 100000, _expenses = 40000, _emis = 10000, _rate = 8.5;
  int _months = 240;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final a = Affordability.of(salary: _salary, expenses: _expenses, emis: _emis, rate: _rate, months: _months);
    final bool short = a.left < 0;
    final String rating = a.safeEmi > _salary * 0.2
        ? 'Comfortable'
        : a.safeEmi > _salary * 0.1
            ? 'Moderate'
            : a.safeEmi > 0
                ? 'Stretched'
                : 'A new loan isn’t advisable';

    return CalcPage(
      title: 'EMI Affordability',
      results: () => {
        'Monthly take-home': formatRupee(_salary),
        'Monthly expenses': formatRupee(_expenses),
        'EMIs now, a month': formatRupee(_emis),
        'Interest rate': formatPercent(_rate),
        'Period of the new loan': formatMonths(_months),
        'Safe new EMI': formatRupee(a.safeEmi),
        'Loan it can carry': formatRupee(a.maxLoan),
        'Income going to EMIs now': formatPercent(a.shareNow),
      },
      children: [
        ResultCard(
          title: 'Safe new EMI, a month',
          value: formatRupee(a.safeEmi),
          note: rating,
          warning: short
              ? 'You are ${formatRupee(-a.left)} short every month as it is.'
              : a.overLimit
                  ? 'Your EMIs already take more than 40% of your income.'
                  : null,
          stats: [
            Stat('Loan it can carry', formatRupee(a.maxLoan)),
            Stat(short ? 'Short each month' : 'Left each month', formatRupee(a.left.abs()), short ? Tone.bad : Tone.good),
          ],
        ),
        SliderCard(
            label: 'Monthly take-home pay',
            value: _salary,
            min: 10000,
            max: 1000000,
            step: 1000,
            typedMin: 1,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _salary = v)),
        SliderCard(
            label: 'Monthly expenses, without EMIs',
            value: _expenses,
            min: 0,
            max: 500000,
            step: 1000,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _expenses = v)),
        SliderCard(
            label: 'EMIs you pay now, a month',
            value: _emis,
            min: 0,
            max: 200000,
            step: 500,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _emis = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 5,
            max: 20,
            step: 0.05,
            typedMin: 0,
            typedMax: 60,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(
            label: 'Time period of the new loan',
            months: _months,
            maxMonths: 360,
            onChanged: (v) => setState(() => _months = v)),
        DetailCard(title: 'How it was worked out', children: [
          DetailRow(label: 'Take-home pay', value: formatRupee(_salary)),
          DetailRow(label: 'Expenses', value: formatLess(_expenses)),
          DetailRow(label: 'EMIs now', value: formatLess(_emis)),
          DetailRow(
              label: short ? 'Short each month' : 'Left each month',
              value: formatRupee(a.left.abs()),
              isBold: true,
              valueColor: short ? c.danger : null),
          const Divider(),
          DetailRow(label: 'Room under the 40% rule', note: 'all EMIs up to 40% of pay', value: formatRupee(a.byIncome)),
          DetailRow(label: 'Half of what is left', value: formatRupee(a.byLeftover)),
          DetailRow(label: 'Safe new EMI, the lower one', value: formatRupee(a.safeEmi), isBold: true),
          const Divider(),
          DetailRow(label: 'Income going to EMIs now', value: formatPercent(a.shareNow)),
          if (a.safeEmi > 0) DetailRow(label: 'With the new loan', value: formatPercent(a.shareAfter)),
        ]),
        InfoNote([
          if (a.overLimit) 'Think about paying off a loan before taking a new one.',
          'Lenders call the share of income going to EMIs the debt-to-income ratio (DTI), and most want it at 40% or less.',
          'Keep 6 months of expenses aside before you borrow.',
        ].join(' ')),
      ],
    );
  }
}
