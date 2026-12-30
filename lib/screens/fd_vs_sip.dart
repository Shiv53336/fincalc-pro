import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'fd_calculator.dart';

class FdVsSipScreen extends StatefulWidget {
  const FdVsSipScreen({Key? key}) : super(key: key);

  @override
  State<FdVsSipScreen> createState() => _FdVsSipScreenState();
}

class _FdVsSipScreenState extends State<FdVsSipScreen> {
  double _amount = 10000, _bankRate = 7, _fundRate = 12, _years = 10;
  bool _monthly = true;

  // Both sides always put in the same money on the same days.
  double _bank(int months) => _monthly
      ? Finance.recurringDeposit(_amount, _bankRate, months)
      : Finance.fixedDeposit(_amount, _bankRate, months);
  double _fund(int months) =>
      _monthly ? Finance.sip(_amount, _fundRate, months) : Finance.lumpSum(_amount, _fundRate, months);

  @override
  Widget build(BuildContext context) {
    final int years = _years.round();
    final String bank = _monthly ? 'RD' : 'FD', fund = _monthly ? 'SIP' : 'Mutual fund';
    final double inBank = _bank(years * 12), inFund = _fund(years * 12);
    final double gap = inFund - inBank;
    final bool same = gap.abs() < 0.5;

    return CalcPage(
      title: 'FD vs SIP',
      results: () => {
        'You pay': _monthly ? 'Every month' : 'Once',
        'Amount': formatRupee(_amount),
        'Period': formatYears(years),
        'Bank interest rate': formatPercent(_bankRate),
        'Fund expected return': formatPercent(_fundRate),
        'The bank gives': formatRupee(inBank),
        'The fund gives': formatRupee(inFund),
      },
      children: [
        ChoiceBar(
            labels: const ['Monthly: RD or SIP', 'One time: FD or mutual fund'],
            selected: _monthly ? 0 : 1,
            onChanged: (i) => setState(() => _monthly = i == 0)),
        ResultCard(
          title: same ? 'Both come to the same' : '${gap > 0 ? fund : bank} gives more, by',
          value: formatRupee(gap.abs()),
          note: 'You put in ${formatRupee(_monthly ? _amount * years * 12 : _amount)} either way',
          stats: [Stat(bank, formatRupee(inBank)), Stat(fund, formatRupee(inFund))],
        ),
        SliderCard(
            label: _monthly ? 'Monthly amount' : 'One-time amount',
            value: _amount,
            min: 500,
            max: _monthly ? 100000 : 10000000,
            step: 500,
            typedMin: 1,
            typedMax: 1000000000,
            onChanged: (v) => setState(() => _amount = v)),
        SliderCard(
            label: '$bank interest rate (a year)',
            kind: SliderKind.percent,
            value: _bankRate,
            min: 3,
            max: 10,
            step: 0.05,
            typedMin: 0,
            typedMax: 20,
            onChanged: (v) => setState(() => _bankRate = v)),
        SliderCard(
            label: '$fund expected return (a year)',
            kind: SliderKind.percent,
            value: _fundRate,
            min: 4,
            max: 25,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _fundRate = v)),
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 1,
            max: 30,
            onChanged: (v) => setState(() => _years = v)),
        TableCard(title: 'Year by year', columns: ['Year', bank, fund], rows: [
          for (int y = 1; y <= years; y++) TableRowData(['$y', formatRupee(_bank(y * 12)), formatRupee(_fund(y * 12))]),
        ]),
        const InfoNote('A bank deposit pays a fixed rate. A mutual fund can give more or less than you expect, and can lose money. '
            '$depositTaxNote Fund profit is taxed when you sell.'),
      ],
    );
  }
}
