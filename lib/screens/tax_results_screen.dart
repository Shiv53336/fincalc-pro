import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../engine/tax_engine.dart';
import '../engine/tax_input.dart';
import '../services/sharing.dart';
import '../services/tax_pdf.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'smart_optimizer_screen.dart';

/// One line of the comparison. The screen and the PDF both use these.
class TaxComparisonRow {
  final String label, newValue, oldValue;
  final bool bold;
  const TaxComparisonRow(this.label, this.newValue, this.oldValue, {this.bold = false});
}

class TaxComparison {
  final TaxInput input;
  final TaxResult newRegime, oldRegime;
  TaxComparison(this.input)
      : newRegime = input.newRegime,
        oldRegime = input.oldRegime;

  double get difference => (newRegime.totalTax - oldRegime.totalTax).abs();
  bool get same => difference == 0;
  bool get newIsLower => newRegime.totalTax < oldRegime.totalTax;

  String get verdict {
    if (same) return 'Both regimes cost you the same.';
    return 'The ${newIsLower ? 'New' : 'Old'} Regime costs you ${formatRupee(difference)} less.';
  }

  List<TaxComparisonRow> get rows {
    String less(double v) => v == 0 ? '–' : '- ${formatRupee(v)}';
    double of(TaxResult r, String label) => r.lines.where((l) => l.label == label).fold(0.0, (s, l) => s + l.amount);
    final labels = <String>{for (final l in oldRegime.lines) l.label, for (final l in newRegime.lines) l.label};
    TaxComparisonRow row(String label, double Function(TaxResult) f, {bool bold = false}) =>
        TaxComparisonRow(label, formatRupee(f(newRegime)), formatRupee(f(oldRegime)), bold: bold);
    final bool rebate = newRegime.rebate > 0 || oldRegime.rebate > 0;
    final bool surcharge = newRegime.surcharge > 0 || oldRegime.surcharge > 0;
    return [
      row('Gross income', (r) => r.grossIncome),
      for (final l in labels) TaxComparisonRow(l, less(of(newRegime, l)), less(of(oldRegime, l))),
      row('Taxable income', (r) => r.taxableIncome, bold: true),
      row('Tax from the slabs', (r) => r.taxBeforeRebate),
      if (rebate) TaxComparisonRow('Rebate (section 156)', less(newRegime.rebate), less(oldRegime.rebate)),
      if (surcharge) row('Surcharge', (r) => r.surcharge),
      row('Cess (4%)', (r) => r.cess),
      row('Tax to pay', (r) => r.totalTax, bold: true),
    ];
  }
}

class TaxResultsScreen extends StatelessWidget {
  final TaxInput input;
  const TaxResultsScreen({Key? key, required this.input}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = TaxComparison(input);
    return CalcPage(
      title: 'Tax Comparison',
      results: () => {
        'Gross income': formatRupee(t.newRegime.grossIncome),
        'New Regime tax': formatRupee(t.newRegime.totalTax),
        'Old Regime tax': formatRupee(t.oldRegime.totalTax),
        'Lower by': formatRupee(t.difference),
      },
      children: [
        Text('${TaxEngine.fyLabel} (${TaxEngine.periodLabel})',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textMed)),
        AppCard(
          color: c.successSoft,
          borderColor: c.success,
          child: Row(children: [
            Icon(Icons.check_circle_rounded, color: c.success, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.verdict, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
                if (!t.same) ...[
                  const SizedBox(height: 2),
                  Text(
                      t.newIsLower
                          ? 'You get the New Regime unless you choose the Old one.'
                          : 'You have to choose the Old Regime. Without a choice you get the New one.',
                      style: TextStyle(fontSize: 13, height: 1.4, color: c.textMed)),
                ],
              ]),
            ),
          ]),
        ),
        if (!input.hasOldRegimeDeductions)
          const InfoNote(
              'The Old Regime figure has no deductions in it, such as HRA, PPF or health insurance. If you have any, go back and add them: the answer can turn round.',
              tone: Tone.warn),
        LayoutBuilder(builder: (context, box) {
          final cards = [
            _TaxCard(result: t.newRegime, name: 'New Regime', lower: t.newIsLower),
            _TaxCard(result: t.oldRegime, name: 'Old Regime', lower: !t.same && !t.newIsLower),
          ];
          if (box.maxWidth / textScaleOf(context) < 250) return Column(spacing: 10, children: cards);
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
              for (final card in cards) Expanded(child: card),
            ]),
          );
        }),
        _ComparisonTable(rows: t.rows),
        AppCard(
          color: c.goldSoft,
          borderColor: c.gold,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Would tax-saving steps help?',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
            const SizedBox(height: 4),
            Text('The Smart Tax Optimiser checks what is left to use, starting from what you typed. It’s free.',
                style: TextStyle(fontSize: 13, height: 1.45, color: c.textMed)),
            const SizedBox(height: 12),
            GoldButton(
                label: 'Open',
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute<void>(builder: (_) => SmartTaxOptimiserScreen(input: input)))),
          ]),
        ),
        ButtonPair(
          OutlinedButton.icon(
              onPressed: () => TaxPdfGenerator.generateAndShare(context, input),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Share PDF')),
          OutlinedButton.icon(
              onPressed: () => shareText(shareMessage(t)),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share')),
        ),
      ],
    );
  }

  /// Says which regime is lower, and leaves the income out.
  static String shareMessage(TaxComparison t) => 'My tax comparison, ${TaxEngine.fyLabel}\n\n'
      '${t.verdict}\n\n'
      'New Regime: ${formatRupee(t.newRegime.totalTax)}\n'
      'Old Regime: ${formatRupee(t.oldRegime.totalTax)}\n\n'
      'Worked out with ${AppInfo.name}';
}

class _TaxCard extends StatelessWidget {
  final TaxResult result;
  final String name;
  final bool lower;
  const _TaxCard({required this.result, required this.name, required this.lower});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: lower ? c.success : c.border, width: lower ? 2 : 1)),
      child: Column(children: [
        Text(name,
            textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textMed)),
        const SizedBox(height: 6),
        FitText(formatRupee(result.totalTax),
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: lower ? c.success : c.text)),
        const SizedBox(height: 4),
        Text(result.totalTax == 0 ? 'No tax to pay' : (lower ? 'Lower tax' : 'Tax for the year'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                fontWeight: lower ? FontWeight.w700 : FontWeight.w400,
                color: lower ? c.success : c.textLight)),
      ]),
    );
  }
}

/// Both regimes line by line, so that the same thing is always side by side.
class _ComparisonTable extends StatelessWidget {
  final List<TaxComparisonRow> rows;
  const _ComparisonTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(builder: (context, box) {
      // On narrow screens or with large text the name goes above its amounts.
      final bool stacked = box.maxWidth / textScaleOf(context) < 300;

      Widget line(String label, String a, String b, {bool bold = false, bool header = false}) {
        final Color front = header ? AppPalette.onHeader : (bold ? c.text : c.textMed);
        final style = TextStyle(fontSize: 14, fontWeight: bold || header ? FontWeight.w700 : FontWeight.w500, color: front);
        Widget value(String v) => Expanded(flex: 4, child: FitText(v, alignment: Alignment.centerRight, style: style));
        final name = Text(label,
            style: TextStyle(
                fontSize: 13, height: 1.3, fontWeight: bold || header ? FontWeight.w700 : FontWeight.w400, color: front));
        if (stacked && label.isNotEmpty) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            name,
            const SizedBox(height: 2),
            Row(children: [value(a), const SizedBox(width: 8), value(b)]),
          ]);
        }
        return Row(children: [
          if (!stacked) Expanded(flex: 5, child: name),
          value(a),
          const SizedBox(width: 8),
          value(b),
        ]);
      }

      return AppCard(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 14, 16, 12), child: CardTitle('How it was worked out')),
          Container(
              color: c.headerStart,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: line('', 'New', 'Old', header: true)),
          for (final r in rows)
            Container(
              color: r.bold ? c.neutralSoft : c.card,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: line(r.label, r.newValue, r.oldValue, bold: r.bold),
            ),
        ]),
      );
    });
  }
}
