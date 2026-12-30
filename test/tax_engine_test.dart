import 'package:fincalc_pro/engine/tax_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Worked examples for FY 2026-27. Each income below is the taxable income, so
/// the helpers add the standard deduction back to get the salary.
void main() {
  TaxResult newTax(double taxable) =>
      TaxEngine.calculateNewRegime(grossSalary: taxable + TaxEngine.newStandardDeduction);
  TaxResult oldTax(double taxable) =>
      TaxEngine.calculateOldRegime(grossSalary: taxable + TaxEngine.oldStandardDeduction);

  void expectTotals(TaxResult Function(double) calculate, Map<int, int> expected) {
    expected.forEach((taxable, total) {
      final r = calculate(taxable.toDouble());
      expect(r.taxableIncome, taxable, reason: 'taxable income');
      expect(r.totalTax, total, reason: 'tax on $taxable');
    });
  }

  test('is set to the current year', () {
    expect(TaxEngine.fyLabel, 'FY 2026-27');
  });

  group('New regime', () {
    test('no tax up to 12 lakh, so up to a salary of 12.75 lakh', () {
      final r = TaxEngine.calculateNewRegime(grossSalary: 1275000);
      expect(r.taxBeforeRebate, 60000);
      expect(r.rebate, 60000);
      expect(r.totalTax, 0);
    });

    test('just above 12 lakh the tax is only the income over 12 lakh, plus cess', () {
      final r = newTax(1210000);
      expect(r.taxBeforeRebate, 61500);
      expect(r.rebate, 51500);
      expect(r.taxAfterRebate, 10000);
      expectTotals(newTax, {1200010: 10, 1210000: 10400, 1270000: 72800, 1270580: 73400});
    });

    test('marginal relief ends once the slab tax is lower', () {
      expect(newTax(1270590).rebate, 0);
      expectTotals(newTax, {1270590: 73410, 1280000: 74880, 1500000: 109200, 2400000: 312000});
    });

    test('surcharge limits, with marginal relief just above each', () {
      expectTotals(newTax, {
        5000000: 1123200,
        5000010: 1123210,
        5100000: 1227200,
        5200000: 1304160,
        10000000: 2951520,
        10100000: 3055520,
        10200000: 3157440,
        20000000: 6673680,
        20100000: 6777680,
      });
    });

    test('surcharge stays at 25% above 5 crore', () {
      expectTotals(newTax, {50000000: 18954000, 60000000: 22854000});
      expect(newTax(60000000).surcharge, 17580000 * 0.25);
    });

    test('standard deduction is never more than the salary', () {
      final r = TaxEngine.calculateNewRegime(grossSalary: 50000, otherIncome: 1500000);
      expect(r.standardDeduction, 50000);
      expect(r.totalTax, 109200);
    });
  });

  group('Old regime', () {
    test('no tax up to 5 lakh, and no marginal relief above it', () {
      expectTotals(oldTax, {500000: 0, 500010: 13000, 1000000: 117000});
    });

    // The Income Tax Department works these three through in its FAQs on
    // computation of tax under the Income-tax Act, 2025.
    test("matches the department's own examples", () {
      expect(oldTax(5100000).surcharge, closeTo(70000, 0.01));
      expectTotals(oldTax, {5100000: 1469000, 10200000: 3425500, 10700000: 3614910});
    });

    test('surcharge limits', () {
      expectTotals(oldTax, {
        5000000: 1365000,
        10000000: 3217500,
        20000000: 6951750,
        20100000: 7055750,
        50000000: 19256250,
        50100000: 19360250,
        60000000: 25379250,
      });
    });

    test('deductions are held to their limits', () {
      final r = TaxEngine.calculateOldRegime(
        grossSalary: 2000000,
        deduction80C: 200000,
        deduction80D: 100000,
        deductionNPS: 80000,
        homeLoanInterest: 300000,
        deduction80TTA: 20000,
      );
      expect(r.totalDeductions, 50000 + 150000 + 75000 + 50000 + 200000 + 10000);
      expect(r.taxableIncome, 1465000);
      expect(r.totalTax, 262080);
    });
  });
}
