import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/widgets.dart' as pw;
import '../engine/finance.dart';
import '../utils/formatters.dart';
import 'emi_pdf.dart';
import 'pdf_service.dart';

class PrepaymentPdfGenerator {
  static Future<void> generateAndShare(BuildContext context,
          {required double loan,
          required double rate,
          required int years,
          required double extra,
          required String how,
          required PrepaymentResult result}) =>
      PdfService.share(context,
          name: 'prepayment-report',
          make: () => build(loan: loan, rate: rate, years: years, extra: extra, how: how, result: result));

  static Future<pw.Document> build(
      {required double loan,
      required double rate,
      required int years,
      required double extra,
      required String how,
      required PrepaymentResult result}) {
    List<String> line(PrepaymentRow r) =>
        [r.label, formatRupee(r.payment), formatRupee(r.interest), formatRupee(r.balance)];
    const colors = {2: pdfRed, 3: pdfNavy};
    return PdfService.build(
      title: 'Loan Prepayment Report',
      subtitle: '${formatRupee(loan)} at ${formatPercent(rate)} for ${formatYears(years)}',
      note: loanPdfNote,
      content: [
        PdfService.boxes([
          ('Interest saved', formatRupee(result.interestSaved), pdfGreen),
          ('Interest without it', formatRupee(result.interestWithout), pdfRed),
          ('Interest with it', formatRupee(result.interestWith), pdfNavy),
        ]),
        ...PdfService.section(
            'Your loan and the extra payment',
            PdfService.facts([
              ('Loan amount', formatRupee(loan)),
              ('Interest rate', '${formatPercent(rate)} a year'),
              ('Monthly EMI', formatRupee(result.emi)),
              ('Extra payment', formatRupee(extra)),
              ('When', how),
              ('Period without it', formatMonths(result.originalMonths)),
              ('Period with it', formatMonths(result.newMonths)),
              ('Ends sooner by', formatMonths(result.monthsSaved)),
            ], bold: const {7})),
        ...PdfService.section(
            'The first year, month by month',
            PdfService.table(const ['Month', 'Paid', 'Interest', 'Still to pay'], [for (final r in result.monthRows) line(r)],
                colors: colors)),
        if (result.yearRows.isNotEmpty)
          ...PdfService.section(
              'After that, each year added up',
              PdfService.table(const ['Year', 'Paid', 'Interest', 'Still to pay'], [for (final r in result.yearRows) line(r)],
                  colors: colors)),
      ],
    );
  }
}
