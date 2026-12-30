import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../engine/finance.dart';
import '../services/sharing.dart';
import '../services/sip_pdf.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class SipCalculatorScreen extends StatefulWidget {
  const SipCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<SipCalculatorScreen> createState() => _SipCalculatorScreenState();
}

/// Months at which a growth table has a row: every year up to ten, then every
/// five, and always the end.
List<int> tableMonths(int months) => [
      for (int y = 1; y * 12 < months; y++)
        if (y <= 10 || y % 5 == 0) y * 12,
      if (months > 0) months,
    ];

class _SipCalculatorScreenState extends State<SipCalculatorScreen> {
  double _monthly = 5000, _rate = 12;
  int _months = 120;

  @override
  Widget build(BuildContext context) {
    final double value = Finance.sip(_monthly, _rate, _months);
    final double invested = _monthly * _months;
    final double returns = value - invested;

    return CalcPage(
      title: 'SIP Calculator',
      results: () => {
        'Monthly SIP': formatRupee(_monthly),
        'Expected return': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Invested': formatRupee(invested),
        'Maturity amount': formatRupee(value),
      },
      children: [
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          barFirst: invested,
          barSecond: returns,
          stats: [
            Stat('Invested', formatRupee(invested)),
            Stat('Returns (${(returns / invested * 100).round()}%)', formatRupee(returns), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Monthly SIP amount',
            value: _monthly,
            min: 500,
            max: 500000,
            step: 500,
            typedMin: 1,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 4,
            max: 30,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(label: 'Time period', months: _months, maxMonths: 480, onChanged: (v) => setState(() => _months = v)),
        ButtonPair(
          OutlinedButton.icon(
              onPressed: () => SipPdfGenerator.generateAndShare(context, monthly: _monthly, rate: _rate, months: _months),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Share PDF')),
          OutlinedButton.icon(
              onPressed: () => shareText('SIP of ${formatRupee(_monthly)} a month\n\n'
                  'Expected return: ${formatPercent(_rate)} a year\n'
                  'Period: ${formatMonths(_months)}\n\n'
                  'Invested: ${formatRupee(invested)}\n'
                  'Returns: ${formatRupee(returns)}\n'
                  'Maturity amount: ${formatRupee(value)}\n\n'
                  'Worked out with ${AppInfo.name}'),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share')),
        ),
        TableCard(title: 'Growth over time', columns: const ['After', 'Invested', 'Value'], rows: [
          for (final m in tableMonths(_months))
            TableRowData([formatMonths(m), formatRupee(_monthly * m), formatRupee(Finance.sip(_monthly, _rate, m))]),
        ]),
        const InfoNote('SIP is a systematic investment plan: the same amount into a mutual fund every month. This is an estimate. Returns move with the market and are not fixed. '
            'Profit above ₹1,25,000 a year from selling equity funds is taxed at 12.5%, plus cess.'),
      ],
    );
  }
}
