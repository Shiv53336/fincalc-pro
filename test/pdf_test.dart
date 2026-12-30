import 'dart:io';
import 'package:fincalc_pro/engine/finance.dart';
import 'package:fincalc_pro/engine/tax_input.dart';
import 'package:fincalc_pro/services/emi_pdf.dart';
import 'package:fincalc_pro/services/prepayment_pdf.dart';
import 'package:fincalc_pro/services/sip_pdf.dart';
import 'package:fincalc_pro/services/tax_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'support.dart';

/// Every report is made, also with amounts at the limits of the boxes. Set
/// PDF_OUT to a folder to keep them and look at them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<int> pagesOf(String name, Future<pw.Document> make) async {
    final doc = await make;
    final bytes = await doc.save();
    final out = Platform.environment['PDF_OUT'];
    if (out != null) File('$out/$name.pdf').writeAsBytesSync(bytes);
    return doc.document.pdfPageList.pages.length;
  }

  Future<pw.Document> prepay(double loan, double rate, int years, double extra) => PrepaymentPdfGenerator.build(
      loan: loan, rate: rate, years: years, extra: extra, how: 'Once, at the end of year 3',
      result: PrepaymentResult.of(loan: loan, rate: rate, years: years, extra: extra, type: PrepaymentType.oneTime, inYear: 3));

  test('SIP: 10 years fit on one page', () async {
    expect(await pagesOf('sip-10-years', SipPdfGenerator.build(monthly: 5000, rate: 12, months: 120)), 1);
    expect(await pagesOf('sip-40-years', SipPdfGenerator.build(monthly: 5000, rate: 12, months: 480)), 2);
    await pagesOf('sip-largest', SipPdfGenerator.build(monthly: 100000000, rate: 50, months: 480));
  });
  test('EMI', () async {
    await pagesOf('emi-20-years', EmiPdfGenerator.build(loan: 5000000, rate: 8.5, months: 240, loanType: 'Home'));
    await pagesOf('emi-30-months', EmiPdfGenerator.build(loan: 10000000000, rate: 60, months: 30, loanType: 'Personal'));
  });
  test('tax', () async {
    await pagesOf('tax-30-lakh', TaxPdfGenerator.build(const TaxInput(salary: 3000000)));
    await pagesOf('tax-everything', TaxPdfGenerator.build(const TaxInput(
        salary: 60000000, other: 999999999999, savingsInterest: 20000, rent: 300000, rentedHomeInterest: 100000,
        employerNps: 112000, basicPay: 800000, professionalTax: 2500, hra: 240000, investments: 150000, healthFamily: 25000,
        healthParents: 50000, parentOver60: true, ownNps: 50000, homeLoan: 200000, donations: 5000, educationLoan: 9000)));
    await pagesOf('tax-sample', TaxPdfGenerator.build(sampleTax));
  });
  test('prepayment', () async {
    await pagesOf('prepayment', prepay(3000000, 8.5, 20, 200000));
    await pagesOf('prepayment-largest', prepay(10000000000, 60, 30, 10000000000));
  });
}
