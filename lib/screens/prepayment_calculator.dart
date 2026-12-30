import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../services/premium_manager.dart';
import '../services/prepayment_pdf.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/premium_gate.dart';
import '../widgets/shared_widgets.dart';

class PrepaymentCalculatorScreen extends StatefulWidget {
  const PrepaymentCalculatorScreen({Key? key}) : super(key: key);

  @override
  State<PrepaymentCalculatorScreen> createState() => _PrepaymentCalculatorScreenState();
}

class _PrepaymentCalculatorScreenState extends State<PrepaymentCalculatorScreen> {
  double _loan = 3000000, _rate = 8.5, _years = 20, _inYear = 3;
  PrepaymentType _type = PrepaymentType.oneTime;

  // Each way of paying keeps its own amount.
  final Map<PrepaymentType, double> _extra = {
    PrepaymentType.oneTime: 200000,
    PrepaymentType.yearly: 50000,
    PrepaymentType.monthly: 5000,
  };

  static const _typeNames = ['One time', 'Every year', 'Every month'];

  /// A payment at the very end of the loan saves nothing, so the last year that
  /// can be chosen is the one before.
  double get _lastYear => max(_years - 1, 1);

  String get _when =>
      _type == PrepaymentType.oneTime ? 'Once, at the end of year ${_inYear.round()}' : _typeNames[_type.index];

  /// On a 1-year loan the end of the year is the last EMI.
  bool get _tooLate => _years == 1 && _type != PrepaymentType.monthly;

  @override
  Widget build(BuildContext context) {
    final double extra = _extra[_type]!;
    final r = PrepaymentResult.of(
        loan: _loan, rate: _rate, years: _years.round(), extra: extra, type: _type, inYear: _inYear.round());

    return CalcPage(
      title: 'Loan Prepayment',
      results: () => {
        'Loan': formatRupee(_loan),
        'Interest rate': formatPercent(_rate),
        'Period': formatYears(_years),
        'Extra payment': formatRupee(extra),
        'When you pay it': _when,
        'Interest saved': formatRupee(r.interestSaved),
        'New period': formatMonths(r.newMonths),
      },
      actions: [
        ValueListenableBuilder(
          valueListenable: PremiumManager.notifier,
          builder: (context, premium, _) => premium
              ? IconButton(
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  tooltip: 'Share PDF',
                  onPressed: () => PrepaymentPdfGenerator.generateAndShare(context,
                      loan: _loan,
                      rate: _rate,
                      years: _years.round(),
                      extra: extra,
                      how: _when,
                      result: r),
                )
              : const SizedBox.shrink(),
        ),
      ],
      children: [
        ResultCard(
          title: 'Interest saved',
          value: formatRupee(r.interestSaved),
          tone: Tone.good,
          note: r.monthsSaved > 0
              ? 'The loan ends ${formatMonths(r.monthsSaved)} sooner'
              : _tooLate
                  ? 'The end of year 1 is this loan’s last EMI, so paying extra then saves nothing. Try “Every month”.'
                  : 'The loan doesn’t end any sooner',
          stats: [
            Stat('Interest without it', formatRupee(r.interestWithout), Tone.bad),
            Stat('Interest with it', formatRupee(r.interestWith)),
            Stat('Monthly EMI', formatRupee(r.emi)),
            Stat('New period', formatMonths(r.newMonths)),
          ],
        ),
        SliderCard(
            label: 'Loan amount',
            value: _loan,
            min: 100000,
            max: 50000000,
            step: 10000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _loan = v)),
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
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 1,
            max: 30,
            onChanged: (v) => setState(() {
                  _years = v;
                  _inYear = min(_inYear, _lastYear);
                })),
        ChoiceBar(
            title: 'Pay extra',
            labels: _typeNames,
            selected: _type.index,
            onChanged: (i) => setState(() => _type = PrepaymentType.values[i])),
        SliderCard(
            label: switch (_type) {
              PrepaymentType.oneTime => 'Extra payment',
              PrepaymentType.yearly => 'Extra at the end of every year',
              PrepaymentType.monthly => 'Extra every month',
            },
            value: extra,
            min: _type == PrepaymentType.monthly ? 500 : 5000,
            max: switch (_type) {
              PrepaymentType.oneTime => 10000000,
              PrepaymentType.yearly => 2000000,
              PrepaymentType.monthly => 200000,
            },
            step: _type == PrepaymentType.monthly ? 500 : 5000,
            typedMin: 1,
            typedMax: 10000000000,
            helper: _type == PrepaymentType.oneTime && _lastYear == 1 ? 'Paid at the end of year 1.' : null,
            onChanged: (v) => setState(() => _extra[_type] = v)),
        if (_type == PrepaymentType.oneTime && _lastYear > 1)
          SliderCard(
              label: 'Paid at the end of year',
              kind: SliderKind.plain,
              value: _inYear,
              min: 1,
              max: _lastYear,
              onChanged: (v) => setState(() => _inYear = v)),
        PremiumGate(
          featureName: 'Full payment table',
          description: 'What you pay, the interest and what is left, for every month of the first year and every year after it. With a PDF.',
          child: TableCard(title: 'What you pay and still owe', columns: const [
            'Month',
            'Paid',
            'Interest',
            'Left'
          ], rows: [
            for (final m in r.monthRows)
              TableRowData([m.label, formatRupee(m.payment), formatRupee(m.interest), formatRupee(m.balance)]),
            if (r.yearRows.isNotEmpty) const TableRowData.line('From here, each row is a whole year added up'),
            for (final y in r.yearRows)
              TableRowData([y.label, formatRupee(y.payment), formatRupee(y.interest), formatRupee(y.balance)]),
          ]),
        ),
        const InfoNote('The EMI stays the same and the loan gets shorter. '
            'Banks can’t charge for paying a floating-rate home loan early. A fixed-rate loan may have a fee.'),
      ],
    );
  }
}
