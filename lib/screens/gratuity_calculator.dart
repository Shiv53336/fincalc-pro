import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class GratuityCalculatorScreen extends StatefulWidget {
  const GratuityCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<GratuityCalculatorScreen> createState() => _GratuityCalculatorScreenState();
}

class _GratuityCalculatorScreenState extends State<GratuityCalculatorScreen> {
  double _basic = 50000;
  int _months = 120;
  bool _covered = true;

  @override
  Widget build(BuildContext context) {
    const double limit = Finance.gratuityLimit;
    final int years = Finance.gratuityYears(_months, covered: _covered);
    final double amount = Finance.gratuity(_basic, years, covered: _covered);
    final bool over = amount > limit;
    final int by = _covered ? 26 : 30;

    return CalcPage(
      title: 'Gratuity Calculator',
      results: () => {
        'Monthly basic + DA': formatRupee(_basic),
        'Length of service': formatMonths(_months),
        'Covered by the law': _covered ? 'Yes' : 'No',
        'Years that count': formatYears(years),
        'Gratuity by the formula': formatRupee(amount),
        'Tax-free': formatRupee(min(amount, limit)),
      },
      children: [
        ChoiceBar(
            labels: const ['Covered by the law', 'Not covered'],
            selected: _covered ? 0 : 1,
            onChanged: (i) => setState(() => _covered = i == 0)),
        ResultCard(
          title: over && _covered ? 'The most the law makes them pay' : 'Gratuity',
          value: formatRupee(over && _covered ? limit : amount),
          warning: !over
              ? null
              : _covered
                  ? 'The formula gives ${formatRupee(amount)}, but an employer only has to pay ₹20,00,000. Anything above that is their choice, and it is taxed.'
                  : 'Only ₹20,00,000 is tax-free. The rest is taxed.',
          stats: [
            Stat('Tax-free', formatRupee(min(amount, limit)), Tone.good),
            if (over) Stat(_covered ? 'Above the limit' : 'Taxed', formatRupee(amount - limit), Tone.bad),
          ],
        ),
        SliderCard(
            label: 'Monthly basic + DA',
            value: _basic,
            min: 5000,
            max: 500000,
            step: 1000,
            typedMin: 1,
            typedMax: 10000000,
            onChanged: (v) => setState(() => _basic = v)),
        PeriodCard(
            label: 'Length of service',
            months: _months,
            minMonths: 12,
            maxMonths: 600,
            helper: _covered
                ? 'More than 6 months counts as a full year.'
                : 'Only full years count.',
            onChanged: (v) => setState(() => _months = v)),
        if (_months < 60)
          const InfoNote(
              'Under 5 years, gratuity is due only to staff on a fixed-term contract, who qualify after 1 year, or if the job ended through death or disablement.',
              tone: Tone.warn),
        DetailCard(title: 'How it was worked out', children: [
          DetailRow(label: 'Monthly basic + DA', value: formatRupee(_basic)),
          DetailRow(label: 'Years that count', value: '$years'),
          DetailRow(label: 'Formula', value: 'basic × 15 × years ÷ $by'),
          DetailRow(label: 'Result', value: formatRupee(amount), isBold: true),
        ]),
        const InfoNote(
            'Since 21 November 2025 the Code on Social Security sets the rules. It covers workplaces with 10 or more people, and divides by 26 working days. '
            'Others usually divide by 30. Permanent staff qualify after 5 years.'),
      ],
    );
  }
}
