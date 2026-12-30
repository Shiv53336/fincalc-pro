import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../engine/tax_engine.dart';
import '../engine/tax_input.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'hra_calculator.dart';
import 'tax_results_screen.dart';

class IncomeTaxInputScreen extends StatefulWidget {
  const IncomeTaxInputScreen({Key? key}) : super(key: key);
  @override
  State<IncomeTaxInputScreen> createState() => _IncomeTaxInputScreenState();
}

class _IncomeTaxInputScreenState extends State<IncomeTaxInputScreen> {
  final _salary = TextEditingController();
  final _other = TextEditingController();
  final _savings = TextEditingController();
  final _rent = TextEditingController();
  final _rentInterest = TextEditingController();
  final _employerNps = TextEditingController();
  final _basic = TextEditingController();
  final _professionalTax = TextEditingController();
  final _hra = TextEditingController();
  final _investments = TextEditingController();
  final _healthFamily = TextEditingController();
  final _healthParents = TextEditingController();
  final _ownNps = TextEditingController();
  final _homeLoan = TextEditingController();
  final _donations = TextEditingController();
  final _eduLoan = TextEditingController();

  late final List<TextEditingController> _all = [
    _salary, _other, _savings, _rent, _rentInterest, _employerNps, _basic, _professionalTax, _hra, //
    _investments, _healthFamily, _healthParents, _ownNps, _homeLoan, _donations, _eduLoan,
  ];

  final _scroll = ScrollController();
  final _basicKey = GlobalKey();
  AgeGroup _age = AgeGroup.below60;
  bool _parentOver60 = false;
  String? _incomeError, _basicError;

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  double _of(TextEditingController c) => AmountField.valueOf(c);

  TaxInput get _input => TaxInput(
        age: _age,
        salary: _of(_salary),
        other: _of(_other),
        savingsInterest: _of(_savings),
        rent: _of(_rent),
        rentedHomeInterest: _of(_rent) > 0 ? _of(_rentInterest) : 0,
        employerNps: _of(_employerNps),
        basicPay: _of(_basic),
        professionalTax: _of(_professionalTax),
        hra: _of(_hra),
        investments: _of(_investments),
        healthFamily: _of(_healthFamily),
        healthParents: _of(_healthParents),
        parentOver60: _parentOver60,
        ownNps: _of(_ownNps),
        homeLoan: _of(_homeLoan),
        donations: _of(_donations),
        educationLoan: _of(_eduLoan),
      );

  void _calculate() {
    final input = _input;
    setState(() {
      _incomeError = input.income <= 0 ? 'Enter your salary, or another income below.' : null;
      _basicError = input.employerNps > 0 && input.basicPay <= 0 ? 'Enter your basic pay. The limit depends on it.' : null;
    });
    if (_incomeError != null) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    if (_basicError != null) {
      Scrollable.ensureVisible(_basicKey.currentContext!, alignment: 0.3, duration: const Duration(milliseconds: 250));
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TaxResultsScreen(input: input)));
  }

  void _clear() => setState(() {
        for (final c in _all) {
          c.clear();
        }
        _age = AgeGroup.below60;
        _parentOver60 = false;
        _incomeError = _basicError = null;
      });

  Future<void> _workOutHra() async {
    final double? exempt = await Navigator.push(
        context, MaterialPageRoute<double>(builder: (_) => const HraCalculatorScreen(forTaxForm: true)));
    if (exempt != null) _hra.text = formatIndian(exempt);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bool senior = _age != AgeGroup.below60;
    return CalcPage(
      title: 'Income Tax Calculator',
      controller: _scroll,
      ad: false,
      actions: [
        IconButton(onPressed: _clear, icon: const Icon(Icons.restart_alt_rounded), tooltip: 'Clear the form'),
      ],
      children: [
        AppCard(
          color: c.accentSoft,
          borderColor: c.accent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(TaxEngine.fyLabel, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
            const SizedBox(height: 2),
            Text('${TaxEngine.periodLabel}. Type your income once: the New and the Old Regime are always compared.',
                style: TextStyle(fontSize: 13, height: 1.45, color: c.textMed)),
          ]),
        ),
        const SectionTitle('Income in the year'),
        AmountField(
          controller: _salary,
          label: 'Annual salary, before tax',
          hint: '12,00,000',
          helper: 'Leave out your employer’s PF. Leave it empty if you have no salary.',
          error: _incomeError,
          onChanged: (_) {
            if (_incomeError != null) setState(() => _incomeError = null);
          },
        ),
        AmountField(
            controller: _other,
            label: 'Other income',
            hint: '0',
            helper: 'Business or freelance profit, FD interest, pension. Not savings interest or rent, which are below.'),
        AmountField(
            controller: _savings,
            label: senior ? 'Interest from savings and deposits' : 'Savings account interest',
            hint: '0',
            helper: 'Counted as income. The Old Regime then takes off up to ${formatRupee(_input.savingsLimit)} of it.'),
        AmountField(
            controller: _rent,
            label: 'Rent you receive',
            hint: '0',
            helper: 'Type the full rent, less municipal tax you paid. We take off the 30% that isn’t taxed.',
            onChanged: (_) => setState(() {})),
        if (_of(_rent) > 0)
          AmountField(controller: _rentInterest, label: 'Loan interest on the rented-out home', hint: '0'),
        ChoiceBar(
            title: 'Your age',
            labels: const ['Below 60', '60 to 79', '80 or more'],
            selected: _age.index,
            onChanged: (i) => setState(() => _age = AgeGroup.values[i])),
        const SectionTitle('Employer’s NPS', note: 'The one deduction here that also cuts New Regime tax.'),
        AmountField(
            controller: _employerNps,
            label: 'What your employer pays into NPS',
            hint: '0',
            helper: 'Only if it is part of the salary above.',
            onChanged: (_) => setState(() {})),
        if (_of(_employerNps) > 0)
          KeyedSubtree(
            key: _basicKey,
            child: AmountField(
              controller: _basic,
              label: 'Your basic pay and dearness allowance, a year',
              hint: '0',
              helper: 'Up to 14% of this counts in the New Regime, and 10% in the Old (private employers).',
              error: _basicError,
              onChanged: (_) {
                if (_basicError != null) setState(() => _basicError = null);
              },
            ),
          ),
        const SectionTitle('Deductions, Old Regime only',
            note: 'Fill these in for a fair comparison. The New Regime doesn’t allow them.'),
        AmountField(
            controller: _investments,
            label: 'Investments (section 123, was 80C)',
            hint: '0',
            limit: TaxInput.investmentsLimit,
            helper: 'PPF, ELSS, your own PF, life insurance, home loan principal. Up to ₹1,50,000 counts.'),
        AmountField(
            controller: _healthFamily,
            label: 'Health insurance, you and family (s.126, was 80D)',
            hint: '0',
            limit: _input.healthFamilyLimit,
            helper: 'Up to ${formatRupee(_input.healthFamilyLimit)} counts.'),
        AmountField(
            controller: _healthParents,
            label: 'Health insurance for your parents',
            hint: '0',
            limit: _input.healthParentsLimit,
            helper: 'Up to ${formatRupee(_input.healthParentsLimit)} counts.'),
        SwitchRow(
            label: 'A parent is 60 or older',
            note: 'Raises the limit for parents to ₹50,000.',
            value: _parentOver60,
            onChanged: (v) => setState(() => _parentOver60 = v)),
        AmountField(
            controller: _ownNps,
            label: 'Your own NPS (s.124, was 80CCD(1B))',
            hint: '0',
            limit: TaxInput.ownNpsLimit,
            helper: 'Up to ₹50,000 counts, on top of investments.'),
        AmountField(
            controller: _homeLoan,
            label: 'Home loan interest (s.22, was 24b)',
            hint: '0',
            limit: TaxInput.homeLoanLimit,
            helper: 'For the home you live in. Up to ₹2,00,000 counts.'),
        AmountField(
            controller: _hra,
            label: 'HRA exemption',
            hint: '0',
            helper: 'The part of your house rent allowance that isn’t taxed. It counts only against a salary.'),
        OutlinedButton.icon(
            onPressed: _workOutHra,
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('Work out my HRA exemption')),
        AmountField(
            controller: _professionalTax,
            label: 'Professional tax you paid (s.19)',
            hint: '0',
            limit: TaxInput.professionalTaxLimit,
            helper: 'On your payslip in some states, and counted only against a salary. At most ₹2,500 a year.'),
        AmountField(
            controller: _donations,
            label: 'Donations that qualify (s.133, was 80G)',
            hint: '0',
            helper: 'Type the part you can deduct. The receipt says whether it is 50% or 100%.'),
        AmountField(
            controller: _eduLoan,
            label: 'Education loan interest (s.129, was 80E)',
            hint: '0',
            helper: 'All the interest you paid in the year. There is no limit.'),
        ElevatedButton(onPressed: _calculate, child: const Text('Calculate Tax')),
        const InfoNote(
            'For people living in India. Capital gains and lottery winnings are taxed at special rates and are not covered.'),
      ],
    );
  }
}
