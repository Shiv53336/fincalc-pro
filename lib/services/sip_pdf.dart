import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/widgets.dart' as pw;
import '../engine/finance.dart';
import '../utils/formatters.dart';
import 'pdf_service.dart';

class SipPdfGenerator {
  static Future<void> generateAndShare(BuildContext context,
          {required double monthly, required double rate, required int months}) =>
      PdfService.share(context, name: 'sip-report', make: () => build(monthly: monthly, rate: rate, months: months));

  static Future<pw.Document> build({required double monthly, required double rate, required int months}) {
    final double value = Finance.sip(monthly, rate, months), invested = monthly * months;
    final ends = [for (int m = 12; m < months; m += 12) m, months];
    return PdfService.build(
      title: 'SIP Report',
      subtitle: '${formatRupee(monthly)} a month at ${formatPercent(rate)} for ${formatMonths(months)}',
      note: 'An estimate. Mutual fund returns move with the market and are not fixed.',
      content: [
        PdfService.boxes([
          ('Maturity amount', formatRupee(value), pdfNavy),
          ('Invested', formatRupee(invested), pdfNavy),
          ('Returns', formatRupee(value - invested), pdfGreen),
        ]),
        ...PdfService.section(
            'What it is based on',
            PdfService.facts([
              ('Monthly SIP amount', formatRupee(monthly)),
              ('Expected return', '${formatPercent(rate)} a year'),
              ('Time period', formatMonths(months)),
            ])),
        ...PdfService.section(
            'Year by year',
            PdfService.table(const ['After', 'Invested', 'Returns', 'Value'], [
              for (final m in ends)
                [
                  formatMonths(m),
                  formatRupee(monthly * m),
                  formatRupee(Finance.sip(monthly, rate, m) - monthly * m),
                  formatRupee(Finance.sip(monthly, rate, m)),
                ],
            ], colors: const {2: pdfGreen, 3: pdfNavy}, widths: const {0: 1.6})),
      ],
    );
  }
}
