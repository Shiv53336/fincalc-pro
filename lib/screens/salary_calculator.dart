import 'package:flutter/material.dart';
import '../engine/salary.dart';
import '../engine/tax_engine.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class SalaryCalculatorScreen extends StatefulWidget {
  const SalaryCalculatorScreen({Key? key}) : super(key: key);
  @override
  State<SalaryCalculatorScreen> createState() => _SalaryCalculatorScreenState();
}

class _SalaryCalculatorScreenState extends State<SalaryCalculatorScreen> {
  final _ctc = TextEditingController();
  final _professionalTax = TextEditingController(text: '2,500');
  bool _metro = true, _pfLimited = false, _hasProfessionalTax = true, _asked = false;
  String? _error;

  @override
  void dispose() {
    _ctc.dispose();
    _professionalTax.dispose();
    super.dispose();
  }

  void _calculate() {
    final bool empty = AmountField.valueOf(_ctc) <= 0;
    setState(() {
      _error = empty ? 'Enter your yearly CTC.' : null;
      _asked = !empty;
    });
    if (!empty) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final double ctc = AmountField.valueOf(_ctc);
    // Once worked out, the answer follows every change.
    final s = _asked && ctc > 0
        ? SalaryBreakdown.of(ctc,
            metro: _metro,
            pfLimited: _pfLimited,
            professionalTax: _hasProfessionalTax ? AmountField.valueOf(_professionalTax) : 0)
        : null;

    return CalcPage(
      title: 'Salary Calculator',
      results: s == null
          ? null
          : () => {
                'Yearly CTC': formatRupee(s.ctc),
                'City': _metro ? 'Metro' : 'Other',
                'PF is taken on': _pfLimited ? '₹25,000 a month' : 'Full basic pay',
                'Professional tax': formatRupee(s.professionalTax),
                'Monthly take-home': formatRupee(s.takeHome / 12),
                'Yearly take-home': formatRupee(s.takeHome),
                'Income tax': formatRupee(s.incomeTax),
                'Your PF': formatRupee(s.pf),
              },
      children: [
        AmountField(
            controller: _ctc,
            label: 'Annual CTC',
            hint: '12,00,000',
            error: _error,
            helper: 'Cost to company: the yearly figure in your offer letter.',
            onChanged: (v) => setState(() {
                  if (v > 0) _error = null;
                })),
        ChoiceBar(
            title: 'Where you live',
            labels: const ['Metro city', 'Other city'],
            selected: _metro ? 0 : 1,
            onChanged: (i) => setState(() => _metro = i == 0)),
        ChoiceBar(
            title: 'Provident fund (PF) is taken on',
            labels: const ['Full basic pay', '₹25,000 a month at most'],
            selected: _pfLimited ? 1 : 0,
            onChanged: (i) => setState(() => _pfLimited = i == 1)),
        SwitchRow(
            label: 'My state charges professional tax',
            note: 'Turn this off for Delhi, Haryana, Uttar Pradesh and Rajasthan, which don’t.',
            value: _hasProfessionalTax,
            onChanged: (v) => setState(() => _hasProfessionalTax = v)),
        if (_hasProfessionalTax)
          AmountField(
              controller: _professionalTax,
              label: 'Professional tax a year',
              limit: 2500,
              helper: 'Your payslip has the exact figure. No state may charge more than ₹2,500.',
              onChanged: (_) => setState(() {})),
        ElevatedButton(onPressed: _calculate, child: const Text('Calculate Take-Home', textAlign: TextAlign.center)),
        if (s != null) ...[
          ResultCard(
            title: 'Monthly take-home',
            value: formatRupee(s.takeHome / 12),
            tone: Tone.good,
            note: '${formatRupee(s.takeHome)} a year, ${(s.takeHome / s.ctc * 100).round()}% of your CTC',
            barFirst: s.takeHome,
            barSecond: s.ctc - s.takeHome,
            barTone: Tone.bad,
          ),
          DetailCard(title: 'What your CTC is made of, a year', children: [
            DetailRow(label: 'Basic', note: '40% of CTC', value: formatRupee(s.basic)),
            DetailRow(label: 'House rent allowance', note: '${_metro ? 50 : 40}% of basic', value: formatRupee(s.hra)),
            DetailRow(label: 'Special allowance', note: 'the rest', value: formatRupee(s.special)),
            DetailRow(label: 'Employer’s PF', note: '12% of PF pay', value: formatRupee(s.pf)),
            const Divider(),
            DetailRow(label: 'Total CTC', value: formatRupee(s.ctc), isBold: true),
          ]),
          DetailCard(title: 'What is taken off, a year', children: [
            DetailRow(label: 'Your PF', note: '12% of PF pay', value: formatRupee(s.pf)),
            DetailRow(label: 'Professional tax', value: formatRupee(s.professionalTax)),
            DetailRow(label: 'Income tax', note: 'New Regime, ${TaxEngine.fyLabel}', value: formatRupee(s.incomeTax)),
            const Divider(),
            DetailRow(label: 'Total taken off', value: formatRupee(s.deductions), isBold: true),
          ]),
          DetailCard(title: 'Your month', children: [
            DetailRow(label: 'Gross salary', value: formatRupee(s.gross / 12)),
            DetailRow(label: 'Your PF', value: formatLess(s.pf / 12)),
            DetailRow(label: 'Professional tax', value: formatLess(s.professionalTax / 12)),
            DetailRow(label: 'Income tax', value: formatLess(s.incomeTax / 12)),
            const Divider(),
            DetailRow(label: 'Take-home', value: formatRupee(s.takeHome / 12), isBold: true),
          ]),
          if (s.pf > SalaryBreakdown.employerPfTaxFree)
            const InfoNote(
                'Your employer pays more than ₹7,50,000 a year into PF. The part above that is taxed as salary, and the income tax here includes it.'),
          const InfoNote('An estimate. Your own take-home depends on how your CTC is split, on bonus and on benefits. '
              'PF pay counts as at least half of total pay, up to ₹25,000 a month. '
              'No professional tax is taken off below ₹10,000 a month; states start at different levels.'),
        ],
      ],
    );
  }
}
