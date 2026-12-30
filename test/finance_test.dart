import 'package:fincalc_pro/engine/finance.dart';
import 'package:fincalc_pro/engine/salary.dart';
import 'package:flutter_test/flutter_test.dart';

/// The right answers were worked out separately, month by month in exact
/// decimals, and not with the formulas in finance.dart.
void main() {
  Matcher rs(num v, [double within = 0.6]) => closeTo(v, within);

  group('SIP and lump sum', () {
    test('SIP of ₹5,000 at 12% for 10 years', () => expect(Finance.sip(5000, 12, 120), rs(1161695.38)));
    test('a rate with decimals is used as it is (19.1%)', () => expect(Finance.sip(5000, 19.1, 120), rs(1803845.30)));
    test('no return gives back what was paid in', () => expect(Finance.sip(5000, 0, 120), 600000));
    test('lump sum of ₹10,000 at 12% for 10 years', () => expect(Finance.lumpSum(10000, 12, 120), rs(31058.48)));
    test('cost of waiting 3 of 20 years: ₹14,76,135 of growth', () {
      expect(Finance.sip(5000, 12, 240), rs(4995739.60));
      expect(Finance.sip(5000, 12, 240) - Finance.sip(5000, 12, 204) - 180000, rs(1476135.45));
    });
    test('inflation over 2 years', () => expect(Finance.inflated(100000, 6, 2), rs(112360)));
  });

  group('Deposits', () {
    test('FD with interest added every quarter', () {
      expect(Finance.fixedDeposit(1000000, 7.25, 60), rs(1432260.56));
      expect(Finance.fixedDeposit(10000, 7, 120), rs(20015.97));
    });
    test('FD for 18 months, and for 20 months with a part quarter', () {
      expect(Finance.fixedDeposit(500000, 7, 18), rs(554851.18));
      expect(Finance.fixedDeposit(100000, 8, 20), rs(114117.79));
    });
    test('RD gives the Post Office’s own table', () {
      expect(Finance.recurringDeposit(100, 6.7, 60), rs(7136.58, 0.01));
      expect(Finance.recurringDeposit(500, 6.7, 60), rs(35682.91, 0.02));
    });
    test('RD for 26 months', () => expect(Finance.recurringDeposit(5000, 7, 26), rs(140687.86)));
    test('FD against SIP, at the same money', () {
      expect(Finance.recurringDeposit(10000, 7, 120), rs(1737017.35));
      expect(Finance.sip(10000, 12, 120) - Finance.recurringDeposit(10000, 7, 120), rs(586373.41));
      // With the same rate on both sides neither may win by much: only how
      // often interest is added differs.
      final gap = Finance.sip(10000, 7, 120) / Finance.recurringDeposit(10000, 7, 120);
      expect(gap, closeTo(1, 0.01));
    });
  });

  group('PPF and Sukanya Samriddhi', () {
    test('PPF of ₹1.5 lakh a year at 7.1%', () {
      expect(Finance.yearlyDeposits(150000, 7.1, depositYears: 15, years: 15).last, rs(4068209.22));
      expect(Finance.yearlyDeposits(150000, 7.1, depositYears: 20, years: 20).last, rs(6658288.17));
    });
    test('Sukanya runs 21 years with 15 years of deposits', () {
      final rows = Finance.yearlyDeposits(150000, 8.2, depositYears: Finance.ssyDepositYears, years: Finance.ssyYears);
      expect(rows.length, 21);
      expect(rows.last, rs(7182119.17));
      expect(rows[15] / rows[14], closeTo(1.082, 1e-9), reason: 'interest goes on after the last deposit');
    });
  });

  group('Loans', () {
    test('EMI', () {
      expect(Finance.emi(5000000, 8.35, 240), rs(42917.65));
      expect(Finance.emi(125000, 12, 36), rs(4151.79));
      expect(Finance.emi(50000, 12, 36), rs(1660.72));
      expect(Finance.emi(500000, 12, 30), rs(19374.06));
      expect(Finance.emi(120000, 0, 12), 10000);
    });
    test('the loan an EMI can pay off is the same sum backwards', () {
      expect(Finance.loanFor(26034.70, 8.5, 240), rs(3000000, 2));
      expect(Finance.loanFor(10000, 0, 12), 120000);
    });
  });

  group('Paying a loan early', () {
    PrepaymentResult run(double extra, PrepaymentType type, {double loan = 3000000, double rate = 8.5, int years = 20, int inYear = 1}) =>
        PrepaymentResult.of(loan: loan, rate: rate, years: years, extra: extra, type: type, inYear: inYear);

    test('once, in year 3', () {
      final r = run(200000, PrepaymentType.oneTime, inYear: 3);
      expect(r.emi, rs(26034.70));
      expect(r.interestSaved, rs(562488.29));
      expect(r.newMonths, 211);
    });
    test('every month', () {
      final a = run(5000, PrepaymentType.monthly), b = run(10000, PrepaymentType.monthly);
      expect(a.interestSaved, rs(1173055.87));
      expect(a.newMonths, 164);
      expect(b.interestSaved, rs(1700093.61));
      expect(b.newMonths, 127);
    });
    test('one EMI more each year', () {
      final r = run(Finance.emi(5000000, 8.5, 240), PrepaymentType.yearly, loan: 5000000);
      expect(r.interestSaved, rs(1029139.17));
      expect(r.newMonths, 201);
    });
    test('a two-year loan shows a real saving', () {
      final r = run(200000, PrepaymentType.oneTime, years: 2);
      expect(r.interestSaved, rs(17106.28));
      expect(r.monthsSaved, 1);
    });
    test('the last payment is what is left, not a whole EMI', () {
      final r = run(200000, PrepaymentType.oneTime, inYear: 3);
      final all = [...r.monthRows, ...r.yearRows];
      // Months 205 to 211: six EMIs and the last ₹18,552.62.
      expect(r.yearRows.last.payment, rs(6 * 26034.70 + 18552.62, 1));
      expect(all.last.balance, 0);
      final paid = all.fold(0.0, (s, x) => s + x.payment), interest = all.fold(0.0, (s, x) => s + x.interest);
      expect(paid - interest, rs(3000000), reason: 'all payments less interest are the loan');
      expect(interest, rs(r.interestWith));
    });
    test('nothing extra saves nothing, and nothing goes below zero', () {
      final r = run(0, PrepaymentType.monthly);
      expect(r.interestSaved, rs(0));
      expect(r.monthsSaved, 0);
      final odd = run(4410000, PrepaymentType.oneTime, loan: 4400000, rate: 12.9, years: 1);
      expect(odd.interestSaved, inInclusiveRange(0, 0.6));
      expect(odd.monthsSaved, 0);
    });
  });

  group('Provident fund', () {
    test('interest is monthly and added once a year; the pension part is taken off', () {
      expect(Finance.pensionShare(15000), 1250);
      expect(Finance.pensionShare(100000), 2083, reason: '8.33% of the ₹25,000 limit, in whole rupees');
      expect(Finance.pensionShare(100000, hasPension: false), 0);
      double after30(double basic, [double opening = 0]) => Finance.providentFund(
          monthly: basic * 0.24 - Finance.pensionShare(basic), rate: 8.25, years: 30, opening: opening);
      expect(after30(100000), rs(32374783.38, 2));
      expect(after30(30000), rs(7558596.82));
      expect(after30(30000, 500000), rs(12951307.93));
    });
    test('the example the testers worked out: ₹2,350.50 a month', () {
      expect(Finance.providentFund(monthly: 2350.5, rate: 8.25, years: 30), rs(3472050.39));
    });
  });

  group('Gratuity', () {
    test('more than six months makes a full year, only for covered staff', () {
      expect(Finance.gratuityYears(66, covered: true), 5);
      expect(Finance.gratuityYears(67, covered: true), 6);
      expect(Finance.gratuityYears(67, covered: false), 5);
    });
    test('15 days of 26, or half a month', () {
      expect(Finance.gratuity(50000, 10, covered: true), rs(288461.54));
      expect(Finance.gratuity(50000, 10, covered: false), rs(250000));
    });
  });

  group('Monthly withdrawals', () {
    test('money that runs out stops after 1 year 10 months', () {
      final r = SwpResult.of(corpus: 1000000, monthly: 50000, rate: 8, years: 15);
      expect(r.runsOut, isTrue);
      expect(r.months, 22);
      expect(r.withdrawn, rs(1076871.19));
      expect(r.years.length, 2);
      expect(r.years[1].withdrawn, rs(476871.19));
      expect(r.withdrawn - 1000000, rs(r.earned));
    });
    test('money that lasts', () {
      final r = SwpResult.of(corpus: 5000000, monthly: 25000, rate: 8, years: 15);
      expect(r.runsOut, isFalse);
      expect(r.balance, rs(7883651.85));
      expect(r.withdrawn, rs(4500000));
      expect(r.years.length, 15);
    });
  });

  test('Goal: what it will cost, and what gets there', () {
    final g = GoalPlan.of(cost: 5000000, years: 10, rate: 12, inflation: 6);
    expect(g.target, rs(8954238.48));
    expect(g.monthly, rs(38539.53));
    expect(g.once, rs(2883025.15));
    // Both ways end at the target.
    expect(Finance.sip(g.monthly, 12, 120), rs(g.target));
    expect(Finance.lumpSum(g.once, 12, 120), rs(g.target));
  });

  group('NPS', () {
    test('who has to buy how much pension', () {
      expect(NpsPlan.minPension(5000000, government: false), 20);
      expect(NpsPlan.minPension(5000000, government: true), 40);
      expect(NpsPlan.minPension(800000, government: true), 0);
    });
    test('leaving early: 80% has to buy a pension, unless there is ₹5 lakh or less', () {
      bool early(int age, int years, bool gov) => NpsPlan.isEarly(age: age, years: years, government: gov);
      expect(early(40, 10, false), isTrue);
      expect(early(45, 15, false), isFalse, reason: '15 years are enough outside government');
      expect(early(60, 5, false), isFalse);
      expect(early(50, 20, true), isTrue, reason: 'government staff who resign');
      expect(NpsPlan.minPension(1032760, government: false, early: true), 80);
      expect(NpsPlan.minPension(1032760, government: true, early: true), 80);
      expect(NpsPlan.minPension(500000, government: false, early: true), 0);
      expect(NpsPlan.minPension(600000, government: false, early: true), 80);
    });
    test('60% is tax-free, cash above that is taxed', () {
      final p = NpsPlan.of(monthly: 5000, rate: 10, years: 30, pensionPercent: 20);
      expect(p.taxFreeCash, rs(p.corpus * 0.6));
      expect(p.taxableCash, rs(p.corpus * 0.2));
      expect(p.pensionCorpus, rs(p.corpus * 0.2));
      expect(p.monthlyPension(6), rs(p.corpus * 0.2 * 0.06 / 12));
      final q = NpsPlan.of(monthly: 5000, rate: 10, years: 30, pensionPercent: 50);
      expect(q.taxableCash, 0);
      expect(q.taxFreeCash, rs(q.corpus * 0.5));
    });
  });

  group('GST', () {
    test('₹99 with 18% inside keeps its paise', () {
      final b = GstBill.of(99, 18, includesTax: true, split: true);
      expect((b.base, b.tax, b.half, b.total), (83.90, 15.10, 7.55, 99));
    });
    test('CGST and SGST are always the same', () {
      // 2.5% of 101 is 2.525, so ₹2.53 twice.
      final b = GstBill.of(101, 5, includesTax: false, split: true);
      expect((b.base, b.half, b.tax, b.total), (101, 2.53, 5.06, 106.06));
      // Between states it is one amount: 5% of 101.
      final i = GstBill.of(101, 5, includesTax: false, split: false);
      expect((i.tax, i.total), (5.05, 106.05));
    });
    test('the lines always add up', () {
      for (int paise = 1; paise < 1300000000; paise = paise * 13 ~/ 9 + 1) {
        final double amount = paise / 100;
        for (final rate in [0.25, 3.0, 5.0, 12.0, 18.0, 28.0, 40.0]) {
          for (final inside in [true, false]) {
            for (final split in [true, false]) {
              final b = GstBill.of(amount, rate, includesTax: inside, split: split);
              expect(b.base + b.tax, closeTo(b.total, 0.0001));
              expect(inside ? b.total : b.base, amount);
              if (split) expect(b.half * 2, closeTo(b.tax, 0.0001));
              expect(b.tax, closeTo(b.base * rate / 100, 0.0151));
            }
          }
        }
      }
    });
  });

  test('HRA: 50% of pay in the big cities, 40% elsewhere, and DA counts', () {
    // ₹50,000 basic, ₹25,000 HRA and ₹30,000 rent a month.
    expect(hraExempt(pay: 600000, hra: 300000, rent: 360000, metro: false), 240000);
    expect(hraExempt(pay: 600000, hra: 300000, rent: 360000, metro: true), 300000);
    expect(hraExempt(pay: 600000, hra: 300000, rent: 50000, metro: true), 0);
  });

  test('tax on selling equity funds: 12.5% and cess on the profit over ₹1.25 lakh', () {
    expect(equityGainsTax(561695.38), rs(56770.4));
    expect(equityGainsTax(125000), 0);
    expect(equityGainsTax(-5), 0);
  });

  group('How much loan', () {
    test('someone who is short every month can’t take a loan', () {
      final a = Affordability.of(salary: 50000, expenses: 45000, emis: 10000, rate: 8.5, months: 240);
      expect(a.left, -5000);
      expect(a.safeEmi, 0);
      expect(a.maxLoan, 0);
      expect(a.overLimit, isFalse);
    });
    test('40% of salary, or half of what is left, whichever is lower', () {
      final a = Affordability.of(salary: 100000, expenses: 40000, emis: 10000, rate: 8.5, months: 240);
      expect(a.byIncome, 30000);
      expect(a.byLeftover, 25000);
      expect(a.safeEmi, 25000);
      expect(a.maxLoan, rs(25000 / 26034.70 * 3000000, 2));
      expect(a.shareAfter, 35);
      expect(Affordability.of(salary: 100000, expenses: 0, emis: 45000, rate: 8.5, months: 240).overLimit, isTrue);
    });
  });

  group('Take-home pay', () {
    SalaryBreakdown of(double ctc, {bool limited = false, double pt = 0}) =>
        SalaryBreakdown.of(ctc, metro: true, pfLimited: limited, professionalTax: pt);

    test('₹15 lakh in Delhi: no professional tax', () {
      final s = of(1500000);
      // Basic 6,00,000; employer PF 72,000; gross 14,28,000; taxable 13,53,000;
      // slab tax 82,950, cess 3,318, so 86,270; less the person's own 72,000.
      expect(s.pf, 72000);
      expect(s.incomeTax, 86270);
      expect(s.takeHome / 12, rs(105810.83));
    });
    test('PF on ₹25,000 only', () {
      final s = of(1500000, limited: true);
      // PF 36,000; gross 14,64,000; taxable 13,89,000; tax 88,350 + 4% = 91,880.
      expect(s.pf, 36000);
      expect(s.incomeTax, 91880);
      expect(s.takeHome / 12, rs(111343.33));
    });
    test('small pay: PF on half of it, no income tax', () {
      // ₹30,000 a month: PF on ₹15,000 is ₹1,800, twice; professional tax 208.33.
      expect(of(360000, pt: 2500).takeHome / 12, rs(26191.67));
      expect(of(100000, pt: 2500).professionalTax, 0, reason: 'below ₹10,000 a month');
    });
    test('₹3 crore: employer PF above ₹7.5 lakh is taxed', () {
      final s = of(30000000);
      expect(s.pf, 1440000);
      // Taxable: 2,85,60,000 + 6,90,000 - 75,000 = 2,91,75,000.
      // Slabs 3,00,000 + 30% of 2,67,75,000 = 83,32,500; surcharge 25%; cess 4%.
      expect(s.incomeTax, 10832250);
    });
    test('the parts add up to the CTC', () {
      for (final ctc in [100000.0, 360000.0, 1500000.0, 30000000.0]) {
        for (final limited in [true, false]) {
          final s = of(ctc, limited: limited, pt: 2500);
          expect(s.basic + s.hra + s.special + s.pf, rs(ctc));
          expect(s.special, greaterThanOrEqualTo(-0.01));
          expect(s.takeHome, rs(ctc - 2 * s.pf - s.professionalTax - s.incomeTax));
        }
      }
    });
  });
}
