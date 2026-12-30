import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../engine/tax_input.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class ElssCalculatorScreen extends StatefulWidget {
  const ElssCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<ElssCalculatorScreen> createState() => _ElssCalculatorScreenState();
}

class _ElssCalculatorScreenState extends State<ElssCalculatorScreen> {
  double _monthly = 5000, _rate = 12, _fdRate = 7;
  int _months = 120, _slab = 3;

  static const List<int> _slabs = [0, 5, 20, 30];

  @override
  Widget build(BuildContext context) {
    final double value = Finance.sip(_monthly, _rate, _months);
    final double invested = _monthly * _months;
    final double profit = value - invested;
    final double saleTax = equityGainsTax(profit);
    final double counted = (_monthly * 12).clamp(0, TaxInput.investmentsLimit).toDouble();
    final double savedAYear = counted * _slabs[_slab] / 100 * 1.04;
    final double savedInAll = savedAYear * _months / 12;
    // The same deposits into a bank, starting on the same day.
    final double bank = Finance.recurringDeposit(_monthly, _fdRate, _months);
    final double gap = value - bank;

    return CalcPage(
      title: 'ELSS Calculator',
      results: () => {
        'Monthly SIP': formatRupee(_monthly),
        'Expected return': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Tax slab': formatPercent(_slabs[_slab].toDouble()),
        'Maturity amount': formatRupee(value),
        'After tax on selling': formatRupee(value - saleTax),
        'Income tax saved a year': formatRupee(savedAYear),
      },
      children: [
        const InfoNote(
            'ELSS is an equity-linked savings scheme: a share fund locked for 3 years from each payment. It saves tax only in the Old Regime, under section 123 (was 80C). Returns move with the market.'),
        ResultCard(
          title: 'Maturity amount',
          value: formatRupee(value),
          stats: [
            Stat('Invested', formatRupee(invested)),
            Stat('Returns', formatRupee(profit), Tone.good),
          ],
        ),
        SliderCard(
            label: 'Monthly SIP amount',
            value: _monthly,
            min: 500,
            max: 100000,
            step: 500,
            typedMin: 1,
            typedMax: 10000000,
            onChanged: (v) => setState(() => _monthly = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 4,
            max: 25,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        PeriodCard(
            label: 'Time period',
            months: _months,
            minMonths: 36,
            maxMonths: 360,
            onChanged: (v) => setState(() => _months = v)),
        ChoiceBar(
            title: 'Your highest Old Regime tax slab',
            labels: [for (final s in _slabs) s == 0 ? 'None' : '$s%'],
            selected: _slab,
            onChanged: (i) => setState(() => _slab = i)),
        DetailCard(title: 'Income tax saved', children: [
          DetailRow(label: 'A year', note: _slab == 0 ? null : '${_slabs[_slab]}% and 4% cess', value: formatRupee(savedAYear), isBold: true),
          DetailRow(label: 'Over ${formatMonths(_months)}', value: formatRupee(savedInAll)),
          if (_monthly * 12 > TaxInput.investmentsLimit)
            DetailRow(label: 'Counted each year, at most', value: formatRupee(TaxInput.investmentsLimit)),
        ]),
        DetailCard(title: 'Tax when you sell', children: [
          DetailRow(label: 'If sold all at once', value: formatRupee(saleTax)),
          DetailRow(label: 'You keep', value: formatRupee(value - saleTax), isBold: true),
        ]),
        DetailCard(title: 'ELSS or a bank deposit', children: [
          DetailRow(label: 'ELSS', note: formatPercent(_rate), value: formatRupee(value)),
          DetailRow(label: 'Recurring deposit', note: formatPercent(_fdRate), value: formatRupee(bank)),
          const Divider(),
          DetailRow(label: 'ELSS gives ${gap >= 0 ? 'more' : 'less'}, before tax', value: formatRupee(gap.abs()), isBold: true),
        ]),
        SliderCard(
            label: 'Bank deposit rate (a year)',
            kind: SliderKind.percent,
            value: _fdRate,
            min: 3,
            max: 10,
            step: 0.05,
            typedMin: 0,
            typedMax: 20,
            onChanged: (v) => setState(() => _fdRate = v)),
        const InfoNote(
            'Profit above ₹1,25,000 a year from selling equity funds is taxed at 12.5%, plus 4% cess (section 198). '
            'Selling over a few years can lower that. Interest on a bank deposit is taxed every year at your slab rate.'),
      ],
    );
  }
}
