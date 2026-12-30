import 'dart:math';

class TaxSlab {
  final double lower;
  final double upper;
  final double rate;
  const TaxSlab(this.lower, this.upper, this.rate);
}

class TaxResult {
  final double grossIncome;
  final double standardDeduction;
  final double totalDeductions;
  final double taxableIncome;
  final double taxBeforeRebate;
  /// Rebate under section 156 (section 87A of the 1961 Act), including the
  /// marginal relief just above the new-regime limit.
  final double rebate;
  final double taxAfterRebate;
  final double surcharge;
  final double cess;
  final double totalTax;
  final String regime;

  const TaxResult({
    required this.grossIncome,
    required this.standardDeduction,
    required this.totalDeductions,
    required this.taxableIncome,
    required this.taxBeforeRebate,
    required this.rebate,
    required this.taxAfterRebate,
    required this.surcharge,
    required this.cess,
    required this.totalTax,
    required this.regime,
  });
}

/// Income tax for a resident individual below 60, for FY 2026-27.
///
/// From 1 April 2026 the Income-tax Act, 2025 applies, and it calls the year a
/// "tax year". Rates: section 202 (new regime) and the First Schedule to the
/// Finance Act, 2026 (old regime). Rebate: section 156. Standard deduction:
/// section 19. Surcharge and its marginal relief: section 3 of the Finance Act,
/// 2026. Rounding: section 516.
///
/// Income taxed at special rates (capital gains, lottery winnings) is not
/// covered.
class TaxEngine {
  static const String fyLabel = 'FY 2026-27';
  static const String taxYearLabel = 'Tax Year 2026-27';
  static const String periodLabel = '1 April 2026 to 31 March 2027';

  static const double newStandardDeduction = 75000;
  static const double oldStandardDeduction = 50000;
  static const double newRebateLimit = 1200000;
  static const double newRebateMax = 60000;
  static const double oldRebateLimit = 500000;
  static const double oldRebateMax = 12500;

  // NEW REGIME slabs (section 202)
  static const List<TaxSlab> newRegimeSlabs = [
    TaxSlab(0, 400000, 0.00),
    TaxSlab(400000, 800000, 0.05),
    TaxSlab(800000, 1200000, 0.10),
    TaxSlab(1200000, 1600000, 0.15),
    TaxSlab(1600000, 2000000, 0.20),
    TaxSlab(2000000, 2400000, 0.25),
    TaxSlab(2400000, double.infinity, 0.30),
  ];

  // OLD REGIME slabs (Individual below 60)
  static const List<TaxSlab> oldRegimeSlabs = [
    TaxSlab(0, 250000, 0.00),
    TaxSlab(250000, 500000, 0.05),
    TaxSlab(500000, 1000000, 0.20),
    TaxSlab(1000000, double.infinity, 0.30),
  ];

  static double _calculateSlabTax(double taxableIncome, List<TaxSlab> slabs) {
    double tax = 0;
    for (final slab in slabs) {
      if (taxableIncome > slab.lower) {
        double taxable = min(taxableIncome, slab.upper) - slab.lower;
        tax += taxable * slab.rate;
      }
    }
    return tax;
  }

  /// Total income and tax are rounded to the nearest Rs.10, ignoring paise.
  /// The tiny addend keeps 1234564.9999999 from losing its last rupee.
  static double _roundToTen(double value) =>
      (((value + 0.0001).floor() + 5) ~/ 10 * 10).toDouble();

  static double _surchargeRate(double taxableIncome, bool isNewRegime) {
    if (taxableIncome <= 5000000) return 0;
    if (taxableIncome <= 10000000) return 0.10;
    if (taxableIncome <= 20000000) return 0.15;
    // The new regime stops at 25%
    if (taxableIncome <= 50000000 || isNewRegime) return 0.25;
    return 0.37;
  }

  /// Surcharge after marginal relief: crossing a surcharge limit can't add more
  /// to the bill than the income earned above that limit.
  static double _calculateSurcharge(double tax, double taxableIncome, {bool isNewRegime = false}) {
    final double rate = _surchargeRate(taxableIncome, isNewRegime);
    if (rate == 0) return 0;

    double limit = 5000000;
    for (final double step in const [10000000.0, 20000000.0, 50000000.0]) {
      if (taxableIncome > step) limit = step;
    }
    final double taxAtLimit = _calculateSlabTax(limit, isNewRegime ? newRegimeSlabs : oldRegimeSlabs);
    final double maxPayable =
        taxAtLimit * (1 + _surchargeRate(limit, isNewRegime)) + (taxableIncome - limit);

    return max(min(tax * rate, maxPayable - tax), 0);
  }

  /// NEW REGIME for FY 2026-27
  static TaxResult calculateNewRegime({
    required double grossSalary,
    double otherIncome = 0,
  }) {
    double grossIncome = grossSalary + otherIncome;
    // Allowed against salary only, so never more than the salary itself
    double stdDeduction = min(newStandardDeduction, grossSalary);
    double taxableIncome = _roundToTen(max(grossIncome - stdDeduction, 0));

    double taxBeforeRebate = _calculateSlabTax(taxableIncome, newRegimeSlabs);

    // Section 156(2): no tax up to 12,00,000. Just above it, the rebate brings
    // the tax down to the income earned over 12,00,000 (marginal relief).
    double rebate = 0;
    if (taxableIncome <= newRebateLimit) {
      rebate = min(taxBeforeRebate, newRebateMax);
    } else {
      rebate = max(taxBeforeRebate - (taxableIncome - newRebateLimit), 0);
    }

    double taxAfterRebate = max(taxBeforeRebate - rebate, 0);
    double surcharge = _calculateSurcharge(taxAfterRebate, taxableIncome, isNewRegime: true);
    double cess = (taxAfterRebate + surcharge) * 0.04;
    double totalTax = _roundToTen(taxAfterRebate + surcharge + cess);

    return TaxResult(
      grossIncome: grossIncome,
      standardDeduction: stdDeduction,
      totalDeductions: stdDeduction,
      taxableIncome: taxableIncome,
      taxBeforeRebate: taxBeforeRebate,
      rebate: rebate,
      taxAfterRebate: taxAfterRebate,
      surcharge: surcharge,
      cess: cess,
      totalTax: totalTax,
      regime: 'New',
    );
  }

  /// OLD REGIME for FY 2026-27
  static TaxResult calculateOldRegime({
    required double grossSalary,
    double otherIncome = 0,
    double deduction80C = 0,
    double deduction80D = 0,
    double deductionNPS = 0,
    double homeLoanInterest = 0,
    double hraExemption = 0,
    double deduction80G = 0,
    double deduction80E = 0,
    double deduction80TTA = 0,
  }) {
    double grossIncome = grossSalary + otherIncome;
    double stdDeduction = min(oldStandardDeduction, grossSalary);

    double ded80C = min(deduction80C, 150000);
    double ded80D = min(deduction80D, 75000);
    double dedNPS = min(deductionNPS, 50000);
    double dedHomeLoan = min(homeLoanInterest, 200000);
    double ded80TTA = min(deduction80TTA, 10000);
    // 80G and 80E have no fixed upper cap — user enters eligible amount directly
    double ded80G = deduction80G;
    double ded80E = deduction80E;

    double totalDeductions =
        stdDeduction + ded80C + ded80D + dedNPS + dedHomeLoan + hraExemption +
        ded80G + ded80E + ded80TTA;
    double taxableIncome = _roundToTen(max(grossIncome - totalDeductions, 0));

    double taxBeforeRebate = _calculateSlabTax(taxableIncome, oldRegimeSlabs);

    // Section 156(1): rebate up to 12,500 if taxable income <= 5,00,000.
    // The old regime has no marginal relief above that.
    double rebate = 0;
    if (taxableIncome <= oldRebateLimit) {
      rebate = min(taxBeforeRebate, oldRebateMax);
    }

    double taxAfterRebate = max(taxBeforeRebate - rebate, 0);
    double surcharge = _calculateSurcharge(taxAfterRebate, taxableIncome);
    double cess = (taxAfterRebate + surcharge) * 0.04;
    double totalTax = _roundToTen(taxAfterRebate + surcharge + cess);

    return TaxResult(
      grossIncome: grossIncome,
      standardDeduction: stdDeduction,
      totalDeductions: totalDeductions,
      taxableIncome: taxableIncome,
      taxBeforeRebate: taxBeforeRebate,
      rebate: rebate,
      taxAfterRebate: taxAfterRebate,
      surcharge: surcharge,
      cess: cess,
      totalTax: totalTax,
      regime: 'Old',
    );
  }
}
