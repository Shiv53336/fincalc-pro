import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../engine/finance.dart';
import '../services/emi_pdf.dart';
import '../services/premium_manager.dart';
import '../services/sharing.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/premium_nudge_sheet.dart';
import '../widgets/shared_widgets.dart';

class EmiCalculatorScreen extends StatefulWidget {
  const EmiCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<EmiCalculatorScreen> createState() => _EmiCalculatorScreenState();
}

class _EmiCalculatorScreenState extends State<EmiCalculatorScreen> {
  static const _names = ['Home', 'Car', 'Personal'];
  static const _starts = [(5000000.0, 8.5, 240), (800000.0, 9.5, 60), (500000.0, 12.0, 36)];
  static const _maxLoan = [50000000.0, 15000000.0, 4000000.0];
  static const _maxMonths = [360, 96, 84];

  int _type = 0;
  double _loan = 5000000, _rate = 8.5;
  int _months = 240;
  Timer? _offer;

  @override
  void dispose() {
    _offer?.cancel();
    super.dispose();
  }

  double get _emi => Finance.emi(_loan, _rate, _months);
  double get _total => _emi * _months;
  double get _interest => _total - _loan;

  /// The person has put in a loan of their own. Only then, and once they have
  /// stopped changing it, is there anything to offer.
  void _change(VoidCallback f) {
    setState(f);
    _offer?.cancel();
    if (!PremiumManager.isPremium) _offer = Timer(const Duration(seconds: 6), _offerPrepayment);
  }

  Future<void> _offerPrepayment() async {
    if (!mounted || _months < 36 || _months % 12 != 0) return;
    // A real sum on their own loan: one extra EMI at the end of every year.
    final r = PrepaymentResult.of(
        loan: _loan, rate: _rate, years: _months ~/ 12, extra: _emi, type: PrepaymentType.yearly);
    if (r.interestSaved < 25000) return;
    await PremiumNudgeSheet.showIfEligible(
      context,
      nudgeId: 'emi_high_interest',
      headline: 'Paying early saves on this loan',
      body: 'One extra EMI of ${formatRupee(_emi)} at the end of every year saves ${formatRupee(r.interestSaved)} in interest '
          'and ends the loan ${formatMonths(r.monthsSaved)} sooner. '
          'You can try this free under Loan Prepayment on Home. Premium adds the full table and a PDF.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return CalcPage(
      title: 'EMI Calculator',
      results: () => {
        'Loan': '${_names[_type]}, ${formatRupee(_loan)}',
        'Interest rate': formatPercent(_rate),
        'Period': formatMonths(_months),
        'Monthly EMI': formatRupee(_emi),
        'Total interest': formatRupee(_interest),
        'Total to pay': formatRupee(_total),
      },
      children: [
        ChoiceBar(
            labels: _names,
            selected: _type,
            onChanged: (i) => setState(() {
                  _offer?.cancel();
                  _type = i;
                  final (loan, rate, months) = _starts[i];
                  _loan = loan;
                  _rate = rate;
                  _months = months;
                })),
        ResultCard(
          title: 'Monthly EMI',
          value: formatRupee(_emi),
          barFirst: _loan,
          barSecond: _interest,
          barTone: Tone.bad,
          stats: [
            Stat('Loan', formatRupee(_loan)),
            Stat('Interest', formatRupee(_interest), Tone.bad),
            Stat('Total to pay', formatRupee(_total)),
          ],
        ),
        SliderCard(
            label: 'Loan amount',
            value: _loan,
            min: 100000,
            max: _maxLoan[_type],
            step: 10000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => _change(() => _loan = v)),
        SliderCard(
            label: 'Interest rate (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 1,
            max: 30,
            step: 0.05,
            typedMin: 0,
            typedMax: 60,
            onChanged: (v) => _change(() => _rate = v)),
        PeriodCard(
            label: 'Time period',
            months: _months,
            maxMonths: _maxMonths[_type],
            helper: 'Tap the period to type months, such as 2 years 6 months.',
            onChanged: (v) => _change(() => _months = v)),
        ButtonPair(
          OutlinedButton.icon(
              onPressed: () => EmiPdfGenerator.generateAndShare(context,
                  loan: _loan, rate: _rate, months: _months, loanType: _names[_type]),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Share PDF')),
          OutlinedButton.icon(
              onPressed: () => shareText('${_names[_type]} loan EMI\n\n'
                  'Loan: ${formatRupee(_loan)}\n'
                  'Interest rate: ${formatPercent(_rate)} a year\n'
                  'Period: ${formatMonths(_months)}\n\n'
                  'Monthly EMI: ${formatRupee(_emi)}\n'
                  'Total interest: ${formatRupee(_interest)}\n'
                  'Total to pay: ${formatRupee(_total)}\n\n'
                  'Worked out with ${AppInfo.name}'),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share')),
        ),
        const InfoNote('EMI is the equal monthly instalment. Fees and insurance are not included, and a floating rate will change it.'),
      ],
    );
  }
}
