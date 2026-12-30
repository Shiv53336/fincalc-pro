import 'dart:math';
import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/widgets.dart' as pw;
import '../engine/finance.dart';
import '../utils/formatters.dart';
import 'pdf_service.dart';

const String loanPdfNote = 'An estimate. Your lender’s own schedule, fees and insurance decide what you pay.';

class EmiPdfGenerator {
  static Future<void> generateAndShare(BuildContext context,
          {required double loan, required double rate, required int months, required String loanType}) =>
      PdfService.share(context,
          name: 'loan-report', make: () => build(loan: loan, rate: rate, months: months, loanType: loanType));

  /// Principal, interest and balance for each year. The last one may be a part year.
  static List<(int, double, double, double)> years(double loan, double rate, int months) {
    final double emi = Finance.emi(loan, rate, months);
    final rows = <(int, double, double, double)>[];
    double balance = loan, principal = 0, interest = 0;
    for (int m = 1; m <= months; m++) {
      final double i = balance * rate / 1200;
      final double p = m == months ? balance : min(emi - i, balance);
      balance -= p;
      principal += p;
      interest += i;
      if (m % 12 == 0 || m == months) {
        rows.add((m, principal, interest, balance));
        principal = interest = 0;
      }
    }
    return rows;
  }

  static Future<pw.Document> build(
      {required double loan, required double rate, required int months, required String loanType}) {
    final double emi = Finance.emi(loan, rate, months), total = emi * months;
    return PdfService.build(
      title: '$loanType Loan Report',
      subtitle: '${formatRupee(loan)} at ${formatPercent(rate)} for ${formatMonths(months)}',
      note: loanPdfNote,
      content: [
        PdfService.boxes([
          ('Monthly EMI', formatRupee(emi), pdfNavy),
          ('Total interest', formatRupee(total - loan), pdfRed),
          ('Total to pay', formatRupee(total), pdfNavy),
        ]),
        ...PdfService.section(
            'Your loan',
            PdfService.facts([
              ('Loan amount', formatRupee(loan)),
              ('Interest rate', '${formatPercent(rate)} a year'),
              ('Time period', formatMonths(months)),
            ])),
        ...PdfService.section(
            'Year by year',
            PdfService.table(const ['After', 'Principal paid', 'Interest paid', 'Still to pay'], [
              for (final (m, p, i, b) in years(loan, rate, months))
                [formatMonths(m), formatRupee(p), formatRupee(i), formatRupee(b)],
            ], colors: const {1: pdfGreen, 2: pdfRed, 3: pdfNavy}, widths: const {0: 1.6})),
      ],
    );
  }
}
