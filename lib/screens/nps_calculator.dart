import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class NpsCalculatorScreen extends StatefulWidget {
  const NpsCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<NpsCalculatorScreen> createState() => _NpsCalculatorScreenState();
}

class _NpsCalculatorScreenState extends State<NpsCalculatorScreen> {
  double _monthly = 5000, _rate = 10, _age = 30, _retire = 60, _pension = 40, _annuity = 6;
  bool _government = false, _onTime = false;

  @override
  Widget build(BuildContext context) {
    final int years = (_retire - _age).round();
    final double corpus = Finance.sip(_monthly, _rate, years * 12);
    final bool before = NpsPlan.isEarly(age: _retire.round(), years: years, government: _government);
    final bool early = before && !_onTime;
    final double least = NpsPlan.minPension(corpus, government: _government, early: early);
    final double pension = max(_pension, least);
    final p = NpsPlan.of(monthly: _monthly, rate: _rate, years: years, pensionPercent: pension);

    return CalcPage(
      title: 'NPS Calculator',
      results: () => {
        'Monthly contribution': formatRupee(_monthly),
        'Expected return': formatPercent(_rate),
        'Job': _government ? 'Government' : 'Private',
        'Current age': formatYears(_age),
        'Retirement age': formatYears(_retire),
        'Part for a pension': formatPercent(pension),
        'Pension rate': formatPercent(_annuity),
        'Savings at retirement': formatRupee(p.corpus),
        'Cash, tax-free': formatRupee(p.taxFreeCash),
        'Cash, taxed': formatRupee(p.taxableCash),
        'Monthly pension': formatRupee(p.monthlyPension(_annuity)),
      },
      children: [
        ResultCard(
          title: 'NPS savings at ${_retire.round()}',
          value: formatRupee(p.corpus),
          note: 'You pay in ${formatRupee(p.invested)}',
          stats: [
            Stat('Cash, tax-free', formatRupee(p.taxFreeCash), Tone.good),
            if (p.taxableCash > 0.5) Stat('Cash, taxed', formatRupee(p.taxableCash), Tone.warn),
            Stat('Monthly pension', formatRupee(p.monthlyPension(_annuity))),
          ],
        ),
        ChoiceBar(
            title: 'Your job',
            labels: const ['Private or own work', 'Government'],
            selected: _government ? 1 : 0,
            onChanged: (i) => setState(() => _government = i == 1)),
        SliderCard(
            label: 'Monthly contribution',
            value: _monthly,
            min: 500,
            max: 200000,
            step: 500,
            typedMin: 1,
            typedMax: 10000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 5,
            max: 15,
            step: 0.1,
            typedMin: 1,
            typedMax: 20,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Current age',
            kind: SliderKind.age,
            value: _age,
            min: 18,
            max: 70,
            onChanged: (v) => setState(() {
                  _age = v;
                  _retire = max(_retire, v + 1);
                })),
        SliderCard(
            label: 'Retirement age',
            kind: SliderKind.age,
            value: _retire,
            min: _age + 1,
            max: 85,
            onChanged: (v) => setState(() => _retire = v)),
        if (before)
          SwitchRow(
              label: _government ? 'My job retires me at this age' : 'My employer retires me then, or I’ll have 15 years in NPS',
              note: _government
                  ? 'Resigning before that counts as leaving early.'
                  : 'Otherwise, going before 60 counts as leaving early.',
              value: _onTime,
              onChanged: (v) => setState(() => _onTime = v)),
        SliderCard(
            label: 'Part used to buy a pension',
            kind: SliderKind.percent,
            value: pension,
            min: least,
            max: 100,
            step: 5,
            helper: least == 0
                ? 'With ${formatRupee(early ? NpsPlan.smallCorpusEarly : NpsPlan.smallCorpus)} or less you can take all of it in cash.'
                : early
                    ? 'You leave early, so at least 80% has to buy a pension.'
                    : 'At least ${least.round()}% has to buy a pension.',
            onChanged: (v) => setState(() => _pension = v)),
        SliderCard(
            label: 'Pension rate (a year)',
            kind: SliderKind.percent,
            value: _annuity,
            min: 4,
            max: 9,
            step: 0.1,
            helper: 'What the insurer pays each year on the money that buys the pension.',
            onChanged: (v) => setState(() => _annuity = v)),
        const InfoNote(
            'NPS is the National Pension System. Since December 2025 people outside government jobs can take up to 80% in cash, and government staff up to 60%. '
            'If you leave early, at most 20% can be cash. '
            'Only 60% of the savings is tax-free, so cash above that is taxed. You can stay in until 85. '
            'In the Old Regime your own payments save tax on up to ₹50,000 a year, under section 124 (was 80CCD(1B)), on top of section 123. '
            'Returns depend on the funds you choose.'),
      ],
    );
  }
}
