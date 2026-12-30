import 'package:fincalc_pro/engine/health.dart';
import 'package:fincalc_pro/engine/tax_engine.dart';
import 'package:fincalc_pro/engine/tax_input.dart';
import 'package:flutter_test/flutter_test.dart';

/// The right answers are worked out by hand in the comments.
void main() {
  group('Income that isn’t salary', () {
    test('₹15 lakh of business income, no salary', () {
      const i = TaxInput(other: 1500000);
      expect(i.newRegime.standardDeduction, 0);
      expect(i.newRegime.taxableIncome, 1500000);
      // 20,000 + 40,000 + 15% of 3,00,000 = 1,05,000; with 4% = 1,09,200.
      expect(i.newRegime.totalTax, 109200);
    });
    test('rent: 30% off in both regimes, and the New Regime takes no loss', () {
      const i = TaxInput(salary: 1500000, rent: 300000);
      // 15,00,000 - 75,000 + 2,10,000 = 16,35,000: 1,20,000 + 7,000 = 1,27,000.
      expect(i.newRegime.taxableIncome, 1635000);
      expect(i.newRegime.totalTax, 132080);
      const big = TaxInput(salary: 1500000, rent: 300000, rentedHomeInterest: 500000);
      expect(big.newRegime.taxableIncome, 1425000, reason: 'the rent goes to nothing, not below');
      // Old: loss is 5,00,000 - 2,10,000 = 2,90,000, held to 2,00,000.
      expect(big.oldRegime.taxableIncome, 1500000 - 50000 - 200000);
    });
  });

  group('Old Regime', () {
    test('₹18 lakh with ₹1.5 lakh invested and ₹25,000 health cover', () {
      const i = TaxInput(salary: 1800000, investments: 150000, healthFamily: 25000);
      // 15,75,000: 1,12,500 + 1,72,500 = 2,85,000; with 4% = 2,96,400.
      expect(i.oldRegime.taxableIncome, 1575000);
      expect(i.oldRegime.totalTax, 296400);
    });
    test('professional tax', () {
      const i = TaxInput(salary: 1500000, professionalTax: 2500);
      // 14,47,500: 1,12,500 + 1,34,250 = 2,46,750; with 4% = 2,56,620.
      expect(i.oldRegime.totalTax, 256620);
      expect(i.newRegime.totalTax, const TaxInput(salary: 1500000).newRegime.totalTax);
    });
    test('health cover: parents below 60 count up to ₹25,000 only', () {
      const young = TaxInput(salary: 1500000, healthFamily: 25000, healthParents: 50000);
      // 14,00,000: 1,12,500 + 1,20,000 = 2,32,500; with 4% = 2,41,800.
      expect(young.oldRegime.totalTax, 241800);
      const old = TaxInput(salary: 1500000, healthFamily: 25000, healthParents: 50000, parentOver60: true);
      expect(old.oldRegime.taxableIncome, 1375000);
      const family = TaxInput(salary: 1500000, healthFamily: 75000);
      expect(family.oldRegime.taxableIncome, 1425000, reason: 'one box can’t take the other’s limit');
      const all60 = TaxInput(age: AgeGroup.from60, salary: 1500000, healthFamily: 80000, healthParents: 80000, parentOver60: true);
      expect(all60.oldRegime.taxableIncome, 1350000);
    });
    test('savings interest: ₹10,000, or ₹50,000 from 60', () {
      const i = TaxInput(salary: 1000000, savingsInterest: 10000);
      // 10,10,000 - 50,000 - 10,000 = 9,50,000: 12,500 + 90,000 = 1,02,500; 1,06,600.
      expect(i.oldRegime.totalTax, 106600);
      const more = TaxInput(salary: 1000000, savingsInterest: 60000);
      expect(more.oldRegime.taxableIncome, 1000000);
      const senior = TaxInput(age: AgeGroup.from60, salary: 1000000, savingsInterest: 60000);
      expect(senior.oldRegime.taxableIncome, 960000);
    });
    test('from 60 and from 80 more is tax-free', () {
      const s60 = TaxInput(age: AgeGroup.from60, salary: 850000);
      // 8,00,000: 5% of 2,00,000 + 20% of 3,00,000 = 70,000; with 4% = 72,800.
      expect(s60.oldRegime.totalTax, 72800);
      const s80 = TaxInput(age: AgeGroup.from80, salary: 850000);
      expect(s80.oldRegime.totalTax, 62400);
      expect(s60.newRegime.totalTax, const TaxInput(salary: 850000).newRegime.totalTax);
    });
  });

  test('employer’s NPS: 14% of basic in the New Regime, 10% in the Old', () {
    const i = TaxInput(salary: 2000000, employerNps: 112000, basicPay: 800000);
    // New: 20,00,000 - 75,000 - 1,12,000 = 18,13,000: 1,20,000 + 42,600; 1,69,104.
    expect(i.newRegime.totalTax, 169100);
    expect(i.oldRegime.taxableIncome, 2000000 - 50000 - 80000);
    const tooMuch = TaxInput(salary: 2000000, employerNps: 300000, basicPay: 800000);
    expect(tooMuch.newRegime.taxableIncome, 1813000);
  });

  test('what belongs to a salary counts only against a salary', () {
    const none = TaxInput(other: 1500000);
    const typed = TaxInput(other: 1500000, hra: 300000, professionalTax: 2500, employerNps: 100000, basicPay: 1000000);
    expect(typed.oldRegime.totalTax, none.oldRegime.totalTax);
    expect(typed.oldRegime.totalTax, 273000);
    expect(typed.newRegime.totalTax, 109200);
    // A salary of 2,00,000 can lose 2,00,000 at most, whatever is typed.
    const small = TaxInput(salary: 200000, other: 1500000, hra: 300000, professionalTax: 2500, employerNps: 100000, basicPay: 1000000);
    expect(small.oldRegime.taxableIncome, 1500000);
    expect(small.newRegime.taxableIncome, 1500000 + 200000 - 75000 - 100000);
  });

  group('Tax-saving tips', () {
    test('promise nothing where the New Regime already costs less', () {
      for (final s in [600000.0, 1200000.0, 1275000.0, 2000000.0, 4000000.0]) {
        expect(TaxTips.of(TaxInput(salary: s)).saving, 0, reason: 'at $s');
      }
      // ₹12 lakh with every tip: 12,00,000 - 50,000 - 1,50,000 - 75,000 - 50,000
      // - 2,00,000 = 6,75,000: 12,500 + 35,000 = 47,500; with 4% = 49,400.
      expect(TaxTips.of(const TaxInput(salary: 1200000)).oldWithAll.totalTax, 49400);
    });
    test('the parts add up, and nothing already used is offered again', () {
      final t = TaxTips.of(const TaxInput(salary: 1800000, investments: 150000, healthFamily: 25000));
      expect(t.tips.any((x) => x.title.startsWith('Investments')), isFalse);
      expect(t.tips.fold(0.0, (s, x) => s + x.saving), closeTo(t.oldNow.totalTax - t.oldWithAll.totalTax, 0.01));
    });
    test('say which regime is cheapest today', () {
      const old = TaxInput(salary: 1500000, hra: 300000, investments: 150000, healthFamily: 25000, healthParents: 50000,
          parentOver60: true, ownNps: 50000, homeLoan: 200000);
      final t = TaxTips.of(old);
      expect((t.newRegime.totalTax, t.oldNow.totalTax), (97500, 49400));
      expect(t.oldIsBest, isTrue);
      expect(t.tips, isEmpty);
      expect(TaxTips.of(const TaxInput(salary: 1500000)).oldIsBest, isFalse);
      expect(TaxTips.of(const TaxInput(salary: 500000)).same, isTrue);
    });
    test('the saving is never more than the tax someone would pay', () {
      for (double s = 0; s <= 12000000; s += 50000) {
        final t = TaxTips.of(TaxInput(salary: s, investments: 100000));
        expect(t.saving, inInclusiveRange(0, t.bestNow), reason: 'at $s');
        final lower = [t.newRegime.totalTax, t.oldNow.totalTax].reduce((a, b) => a < b ? a : b);
        expect(t.bestNow, lower);
      }
    });
  });

  test('every line taken off adds up to the total, for many mixtures', () {
    for (final s in [0.0, 30000.0, 900000.0, 5200000.0]) {
      for (final r in [0.0, 240000.0]) {
        for (final age in AgeGroup.values) {
          final i = TaxInput(
              age: age, salary: s, rent: r, rentedHomeInterest: 90000, other: 12000, savingsInterest: 14000,
              professionalTax: 2400, hra: 60000, investments: 170000, healthFamily: 30000, healthParents: 60000,
              ownNps: 60000, homeLoan: 210000, donations: 5000, educationLoan: 8000, employerNps: 40000, basicPay: 300000);
          for (final t in [i.newRegime, i.oldRegime]) {
            expect(t.lines.fold(0.0, (a, l) => a + l.amount), closeTo(t.totalDeductions, 0.001));
            expect(t.lines.every((l) => l.amount >= 0), isTrue);
            expect(t.taxableIncome, greaterThanOrEqualTo(0));
            expect(t.totalTax, closeTo(t.taxBeforeRebate - t.rebate + t.surcharge + t.cess, 5.001));
          }
        }
      }
    }
  });

  group('Health score', () {
    HealthScore of({double income = 100000, double expenses = 40000, double emi = 10000, double invest = 20000, double saved = 300000, bool health = true, bool life = true, bool newRegime = true, bool used = false}) =>
        HealthScore.of(
            income: income, expenses: expenses, emi: emi, investments: invest, emergency: saved,
            healthCover: health, lifeCover: life, newRegime: newRegime, investmentsUsed: used);
    test('all good is 100 and has no tips', () {
      final h = of();
      expect(h.total, 100);
      expect(h.tips, isEmpty);
      expect(h.parts.fold(0, (s, p) => s + p.outOf), 100);
    });
    test('the New Regime is not marked down', () => expect(of(newRegime: true).total, of(newRegime: false, used: true).total));
    test('money that isn’t there can’t be invested', () {
      final h = of(expenses: 95000, emi: 10000, invest: 50000);
      expect(h.warnings, isNotEmpty);
      expect(h.parts[0].marks, 0);
      expect(h.parts[2].marks, 0);
    });
    test('no income doesn’t break it', () => expect(of(income: 0, expenses: 0, emi: 0, invest: 0, saved: 0).total, inInclusiveRange(0, 100)));
    test('tips never tell someone with 25% of EMIs to go below 30%', () {
      final tip = of(emi: 25000, expenses: 30000).tips.firstWhere((t) => t.contains('your EMIs'));
      expect(tip, contains('20%'));
      expect(tip, isNot(contains('30%')));
    });
  });
}
