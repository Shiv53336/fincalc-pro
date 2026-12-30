import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../engine/tax_engine.dart';
import '../engine/tax_input.dart';
import '../screens/tax_results_screen.dart' show TaxComparison;
import '../utils/formatters.dart';
import 'pdf_service.dart';

class TaxPdfGenerator {
  static Future<void> generateAndShare(BuildContext context, TaxInput input) =>
      PdfService.share(context, name: 'tax-report', make: () => build(input));

  static List<List<String>> _slabs(List<TaxSlab> slabs) => [
        for (final s in slabs)
          [
            s.upper == double.infinity
                ? 'Above ${formatRupee(s.lower)}'
                : s.lower == 0
                    ? 'Up to ${formatRupee(s.upper)}'
                    : '${formatRupee(s.lower)} to ${formatRupee(s.upper)}',
            '${(s.rate * 100).round()}%'
          ],
      ];

  static Future<pw.Document> build(TaxInput input) {
    final t = TaxComparison(input);
    final rows = t.rows;
    final PdfColor newColor = t.same ? pdfNavy : (t.newIsLower ? pdfGreen : pdfText);
    final PdfColor oldColor = t.same ? pdfNavy : (t.newIsLower ? pdfText : pdfGreen);
    final String who = switch (input.age) {
      AgeGroup.below60 => 'below 60',
      AgeGroup.from60 => 'aged 60 to 79',
      AgeGroup.from80 => 'aged 80 or more',
    };
    final notes = [
      'New Regime: ₹75,000 standard deduction. No tax up to a taxable income of ₹12,00,000 (section 156), and just above that the tax is never more than the income over it.',
      'Old Regime: ₹50,000 standard deduction. No tax up to a taxable income of ₹5,00,000.',
      'Cess is 4% of tax plus surcharge. Surcharge starts above ₹50,00,000.',
      'Section numbers are from the Income-tax Act, 2025, in force since 1 April 2026.',
      'For a person $who living in India. Capital gains and other income taxed at special rates are not covered.',
      if (!input.hasOldRegimeDeductions) 'No Old Regime deductions were entered. With some, the comparison can turn round.',
    ];
    return PdfService.build(
      title: 'Income Tax Comparison',
      subtitle: '${TaxEngine.fyLabel} (${TaxEngine.periodLabel})',
      note: 'An estimate, not tax advice. A tax professional can check your own case.',
      content: [
        pw.Text(t.verdict, style: pw.TextStyle(color: pdfText, fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        PdfService.boxes([
          ('New Regime tax', formatRupee(t.newRegime.totalTax), newColor),
          ('Old Regime tax', formatRupee(t.oldRegime.totalTax), oldColor),
        ]),
        ...PdfService.section(
            'How it was worked out',
            PdfService.table(const ['', 'New Regime', 'Old Regime'], [for (final r in rows) [r.label, r.newValue, r.oldValue]],
                boldRows: {for (int i = 0; i < rows.length; i++) if (rows[i].bold) i},
                widths: const {0: 1.6, 1: 1, 2: 1})),
        ...PdfService.section(
            'Tax slabs, ${TaxEngine.fyLabel}',
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Expanded(
                  child: PdfService.table(const ['New Regime', 'Rate'], _slabs(TaxEngine.newRegimeSlabs),
                      widths: const {0: 3, 1: 1}, row: 3.5)),
              pw.SizedBox(width: 12),
              pw.Expanded(
                  child: PdfService.table(const ['Old Regime', 'Rate'], _slabs(TaxEngine.oldSlabsFor(input.age)),
                      widths: const {0: 3, 1: 1}, row: 3.5)),
            ]),
            needs: 190),
        ...PdfService.section(
            'Notes',
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              for (final n in notes)
                pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text('• $n', style: const pw.TextStyle(color: pdfGrey, fontSize: 9))),
            ]),
            needs: 110),
      ],
    );
  }
}
