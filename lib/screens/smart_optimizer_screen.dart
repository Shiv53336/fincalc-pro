import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../engine/tax_engine.dart';
import '../engine/tax_input.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class SmartTaxOptimiserScreen extends StatefulWidget {
  /// What was typed on the tax form. Without it this screen asks for a salary.
  final TaxInput? input;
  const SmartTaxOptimiserScreen({Key? key, this.input}) : super(key: key);
  @override
  State<SmartTaxOptimiserScreen> createState() => _SmartTaxOptimiserScreenState();
}

class _SmartTaxOptimiserScreenState extends State<SmartTaxOptimiserScreen> {
  final _salary = TextEditingController();

  @override
  void dispose() {
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final TaxInput input = widget.input ?? TaxInput(salary: AmountField.valueOf(_salary));
    final bool ready = input.income > 0;
    final tips = TaxTips.of(input);
    final double none = tips.bestNow;

    return CalcPage(title: 'Smart Tax Optimiser', children: [
      if (widget.input == null)
        AmountField(
            controller: _salary,
            label: 'Annual salary, before tax',
            hint: '18,00,000',
            helper: 'Have deductions or other income already? Use the Income Tax screen, then open this from its result.',
            onChanged: (_) => setState(() {})),
      if (ready) ...[
        ResultCard(
          title: 'You could save',
          value: formatRupee(tips.saving),
          tone: tips.saving > 0 ? Tone.good : Tone.plain,
          note: none == 0
              ? 'You pay no tax as it is, so there is nothing to do.'
              : tips.saving > 0
                  ? 'by using the steps below and choosing the Old Regime'
                  : tips.oldIsBest
                      ? 'The Old Regime is already your cheapest, and you have used every step here. Remember to choose it: without a choice you get the New one.'
                      : tips.same
                          ? 'Both regimes cost you the same, and no step here lowers that.'
                          : 'The New Regime is already your cheapest. Tax-saving investments can’t beat it at this income.',
        ),
        DetailCard(title: 'Your tax for ${TaxEngine.fyLabel}', children: [
          DetailRow(label: 'New Regime', value: formatRupee(tips.newRegime.totalTax), isBold: !tips.oldIsBest),
          DetailRow(label: 'Old Regime, as things stand', value: formatRupee(tips.oldNow.totalTax), isBold: tips.oldIsBest),
          if (tips.tips.isNotEmpty)
            DetailRow(label: 'Old Regime, with every step used', value: formatRupee(tips.oldWithAll.totalTax)),
          const Divider(),
          DetailRow(label: 'Worked out on income of', value: formatRupee(tips.newRegime.grossIncome)),
        ]),
        if (tips.saving > 0) ...[
          const SectionTitle('Steps', note: 'What each one takes off your Old Regime tax, in this order.'),
          for (int i = 0; i < tips.tips.length; i++)
            AppCard(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(8)),
                  child: FitText('${i + 1}', style: TextStyle(fontWeight: FontWeight.w700, color: c.accent)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tips.tips[i].title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.text)),
                    const SizedBox(height: 4),
                    Text(tips.tips[i].detail, style: TextStyle(fontSize: 13, height: 1.45, color: c.textMed)),
                    const SizedBox(height: 6),
                    Text('Takes off ${formatRupee(tips.tips[i].saving)}',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.success)),
                  ]),
                ),
              ]),
            ),
        ],
        InfoNote('An estimate for ${TaxEngine.fyLabel}'
            '${input.age == AgeGroup.below60 && widget.input == null ? ', for someone below 60' : ''}. '
            'Steps like insurance and investments cost money too, so take them only if you want them anyway. '
            'A tax professional can check your own case.'),
      ] else
        const InfoNote('Enter your salary to see whether tax-saving steps would help you.'),
    ]);
  }
}
