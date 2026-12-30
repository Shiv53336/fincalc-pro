import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class CostOfDelayScreen extends StatefulWidget {
  const CostOfDelayScreen({Key? key}) : super(key: key);

  @override
  State<CostOfDelayScreen> createState() => _CostOfDelayScreenState();
}

class _CostOfDelayScreenState extends State<CostOfDelayScreen> {
  double _monthly = 5000, _rate = 12, _years = 20, _delay = 3;

  @override
  Widget build(BuildContext context) {
    final int years = _years.round(), delay = _delay.round();
    double after(int y) => Finance.sip(_monthly, _rate, max(y, 0) * 12);
    final double now = after(years), later = after(years - delay);
    final double notPaid = _monthly * delay * 12;
    final double growthLost = now - later - notPaid;

    return CalcPage(
      title: 'Cost of Delay',
      results: () => {
        'Monthly SIP': formatRupee(_monthly),
        'Expected return': formatPercent(_rate),
        'Period': formatYears(years),
        'Years you wait': formatYears(delay),
        'If you start now': formatRupee(now),
        'If you wait': formatRupee(later),
        'Growth lost': formatRupee(growthLost),
      },
      children: [
        ResultCard(
          title: 'Growth lost by waiting ${formatYears(delay)}',
          value: formatRupee(growthLost),
          tone: Tone.bad,
          note: 'You end with ${formatRupee(now - later)} less. ${formatRupee(notPaid)} of that is money you didn’t pay in, '
              'and the rest is growth you missed.',
          stats: [
            Stat('Start now', formatRupee(now), Tone.good),
            Stat('Start after ${formatYears(delay)}', formatRupee(later)),
          ],
        ),
        SliderCard(
            label: 'Monthly SIP amount',
            value: _monthly,
            min: 500,
            max: 100000,
            step: 500,
            typedMin: 1,
            typedMax: 100000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 4,
            max: 20,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Time period, from today',
            kind: SliderKind.years,
            value: _years,
            min: 5,
            max: 40,
            onChanged: (v) => setState(() {
                  _years = v;
                  _delay = min(_delay, v - 1);
                })),
        SliderCard(
            label: 'Years you wait',
            kind: SliderKind.years,
            value: _delay,
            min: 1,
            max: min(_years - 1, 15),
            onChanged: (v) => setState(() => _delay = v)),
        DetailCard(title: 'Side by side', children: [
          DetailRow(label: 'Paid in, starting now', value: formatRupee(_monthly * years * 12)),
          DetailRow(label: 'Paid in, after waiting', value: formatRupee(_monthly * (years - delay) * 12)),
          const Divider(),
          DetailRow(label: 'Worth, starting now', value: formatRupee(now), isBold: true),
          DetailRow(label: 'Worth, after waiting', value: formatRupee(later), isBold: true),
        ]),
        TableCard(title: 'Year by year', columns: const ['Year', 'Start now', 'After waiting'], strong: 1, rows: [
          for (int y = 1; y <= years; y++)
            TableRowData(['$y', formatRupee(after(y)), y <= delay ? '–' : formatRupee(after(y - delay))]),
        ]),
        const InfoNote('An estimate. Market returns are not fixed.'),
      ],
    );
  }
}
