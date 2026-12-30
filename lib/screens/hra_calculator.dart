import 'package:flutter/material.dart';
import '../engine/finance.dart';
import '../engine/tax_engine.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class HraCalculatorScreen extends StatefulWidget {
  /// Opened from the tax form: gives the exempt amount back to it.
  final bool forTaxForm;
  const HraCalculatorScreen({Key? key, this.forTaxForm = false}) : super(key: key);
  @override
  State<HraCalculatorScreen> createState() => _HraCalculatorScreenState();
}

class _HraCalculatorScreenState extends State<HraCalculatorScreen> {
  final _basic = TextEditingController();
  final _hra = TextEditingController();
  final _rent = TextEditingController();
  bool _metro = true, _monthly = true, _asked = false;

  @override
  void dispose() {
    _basic.dispose();
    _hra.dispose();
    _rent.dispose();
    super.dispose();
  }

  String? _missing(TextEditingController c, String what) =>
      _asked && AmountField.valueOf(c) <= 0 ? 'Enter $what.' : null;

  @override
  Widget build(BuildContext context) {
    final int times = _monthly ? 12 : 1;
    final double basic = AmountField.valueOf(_basic) * times;
    final double hra = AmountField.valueOf(_hra) * times;
    final double rent = AmountField.valueOf(_rent) * times;
    final bool done = _asked && basic > 0 && hra > 0 && rent > 0;
    final double exempt = done ? hraExempt(pay: basic, hra: hra, rent: rent, metro: _metro) : 0;
    final String per = _monthly ? 'a month' : 'a year';
    void changed(double _) => setState(() {});

    return CalcPage(
      title: 'HRA Calculator',
      results: !done || widget.forTaxForm
          ? null
          : () => {
                'Basic + DA a year': formatRupee(basic),
                'HRA a year': formatRupee(hra),
                'Rent a year': formatRupee(rent),
                'City': _metro ? '50% city' : '40% city',
                'HRA exempt': formatRupee(exempt),
                'HRA taxed': formatRupee(hra - exempt),
              },
      children: [
        ChoiceBar(
            title: 'Type the amounts',
            labels: const ['For a month', 'For a year'],
            selected: _monthly ? 0 : 1,
            onChanged: (i) => setState(() => _monthly = i == 0)),
        AmountField(
            controller: _basic,
            label: 'Basic + dearness allowance, $per',
            hint: _monthly ? '50,000' : '6,00,000',
            helper: 'Dearness allowance (DA) counts if your job terms include it for retirement benefits.',
            error: _missing(_basic, 'your basic pay'),
            onChanged: changed),
        AmountField(
            controller: _hra,
            label: 'HRA you get, $per',
            hint: _monthly ? '25,000' : '3,00,000',
            error: _missing(_hra, 'the house rent allowance on your payslip'),
            onChanged: changed),
        AmountField(
            controller: _rent,
            label: 'Rent you pay, $per',
            hint: _monthly ? '30,000' : '3,60,000',
            error: _missing(_rent, 'the rent you pay'),
            onChanged: changed),
        ChoiceBar(
            title: 'Where you live',
            labels: const ['8 metros (50%)', 'Other cities (40%)'],
            selected: _metro ? 0 : 1,
            onChanged: (i) => setState(() => _metro = i == 0)),
        const InfoNote(
            '${TaxEngine.fyLabel}: the 50% limit applies in Mumbai, Delhi, Kolkata, Chennai, Bengaluru, Hyderabad, Pune and Ahmedabad. '
            'HRA is exempt only if you choose the Old Regime.'),
        ElevatedButton(
            onPressed: () => setState(() {
                  _asked = true;
                  if (basic > 0 && hra > 0 && rent > 0) FocusScope.of(context).unfocus();
                }),
            child: const Text('Calculate HRA')),
        if (done) ...[
          ResultCard(
            title: 'HRA exempt, a year',
            value: formatRupee(exempt),
            tone: Tone.good,
            stats: [Stat('HRA you get', formatRupee(hra)), Stat('Taxed', formatRupee(hra - exempt), Tone.bad)],
          ),
          DetailCard(title: 'The lowest of these three is exempt', children: [
            DetailRow(label: 'HRA you get', value: formatRupee(hra)),
            DetailRow(label: 'Rent less 10% of basic', value: formatRupee((rent - basic * 0.1).clamp(0, double.infinity))),
            DetailRow(label: '${_metro ? 50 : 40}% of basic', value: formatRupee(basic * (_metro ? 0.5 : 0.4))),
          ]),
          if (widget.forTaxForm)
            ElevatedButton(onPressed: () => Navigator.pop(context, exempt), child: const Text('Use this in my tax form')),
        ],
      ],
    );
  }
}
