import 'dart:math';

class TaxSlab {
  final double lower;
  final double upper;
  final double rate;
  const TaxSlab(this.lower, this.upper, this.rate);
}

/// One line taken off the income, in the order it is shown.
class TaxLine {
  final String label;
  final double amount;
  const TaxLine(this.label, this.amount);
}

/// The First Schedule gives a larger tax-free amount from 60 and from 80. It
/// matters in the Old Regime only.
enum AgeGroup { below60, from60, from80 }

class TaxResult {
  /// What was taken off, line by line. Adds up to [totalDeductions].
  final List<TaxLine> lines;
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
    this.lines = const [],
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

/// Income tax for a resident individual, for FY 2026-27.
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

  static const List<TaxSlab> oldRegimeSlabs60 = [
    TaxSlab(0, 300000, 0.00),
    TaxSlab(300000, 500000, 0.05),
    TaxSlab(500000, 1000000, 0.20),
    TaxSlab(1000000, double.infinity, 0.30),
  ];

  static const List<TaxSlab> oldRegimeSlabs80 = [
    TaxSlab(0, 500000, 0.00),
    TaxSlab(500000, 1000000, 0.20),
    TaxSlab(1000000, double.infinity, 0.30),
  ];

  static List<TaxSlab> oldSlabsFor(AgeGroup age) => switch (age) {
        AgeGroup.below60 => oldRegimeSlabs,
        AgeGroup.from60 => oldRegimeSlabs60,
        AgeGroup.from80 => oldRegimeSlabs80,
      };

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
  static double _calculateSurcharge(double tax, double taxableIncome, List<TaxSlab> slabs, {bool isNewRegime = false}) {
    final double rate = _surchargeRate(taxableIncome, isNewRegime);
    if (rate == 0) return 0;

    double limit = 5000000;
    for (final double step in const [10000000.0, 20000000.0, 50000000.0]) {
      if (taxableIncome > step) limit = step;
    }
    final double taxAtLimit = _calculateSlabTax(limit, slabs);
    final double maxPayable =
        taxAtLimit * (1 + _surchargeRate(limit, isNewRegime)) + (taxableIncome - limit);

    return max(min(tax * rate, maxPayable - tax), 0);
  }

  /// The most an employer's NPS payment can take off, as a part of basic pay
  /// plus dearness allowance (section 124; private employers in the Old Regime).
  static const double employerNpsNew = 0.14;
  static const double employerNpsOld = 0.10;

  /// Part of the rent taken off for repairs, whatever was spent (section 22).
  static const double rentAllowance = 0.30;

  /// The most a loss on house property can take off other income in the Old
  /// Regime. In the New Regime it takes off nothing.
  static const double houseLossLimit = 200000;

  /// NEW REGIME for FY 2026-27
  static TaxResult calculateNewRegime({
    required double grossSalary,
    double otherIncome = 0,
    double rent = 0,
    double rentedHomeInterest = 0,
    double employerNps = 0,
    double basicPay = 0,
  }) {
    double grossIncome = grossSalary + otherIncome + rent;
    // Allowed against salary only, so never more than the salary itself
    double stdDeduction = min(newStandardDeduction, grossSalary);
    // It is part of the salary, so it can't take off more than that.
    double dedEmployer = min(min(employerNps, basicPay * employerNpsNew), grossSalary - stdDeduction);
    // The loan interest can bring the rent down to nothing, but not below.
    double dedRent = min(rent * rentAllowance, rent);
    double dedInterest = min(rentedHomeInterest, rent - dedRent);
    final List<TaxLine> lines = [
      TaxLine('Standard deduction', stdDeduction),
      if (dedEmployer > 0) TaxLine('Employer’s NPS', dedEmployer),
      if (dedRent > 0) TaxLine('30% of rent', dedRent),
      if (dedInterest > 0) TaxLine('Loan interest, rented home', dedInterest),
    ];
    double totalDeductions = lines.fold(0.0, (s, l) => s + l.amount);
    double taxableIncome = _roundToTen(max(grossIncome - totalDeductions, 0));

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
    double surcharge = _calculateSurcharge(taxAfterRebate, taxableIncome, newRegimeSlabs, isNewRegime: true);
    double cess = (taxAfterRebate + surcharge) * 0.04;
    double totalTax = _roundToTen(taxAfterRebate + surcharge + cess);

    return TaxResult(
      lines: lines,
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
      regime: 'New',
    );
  }

  /// OLD REGIME for FY 2026-27
  ///
  /// [healthLimit] and [savingsLimit] depend on who is insured and on age:
  /// [TaxInput] works them out.
  static TaxResult calculateOldRegime({
    required double grossSalary,
    double otherIncome = 0,
    double rent = 0,
    double rentedHomeInterest = 0,
    double employerNps = 0,
    double basicPay = 0,
    double professionalTax = 0,
    double deduction80C = 0,
    double deduction80D = 0,
    double healthLimit = 75000,
    double deductionNPS = 0,
    double homeLoanInterest = 0,
    double hraExemption = 0,
    double deduction80G = 0,
    double deduction80E = 0,
    double deduction80TTA = 0,
    double savingsLimit = 10000,
    AgeGroup age = AgeGroup.below60,
  }) {
    double grossIncome = grossSalary + otherIncome + rent;
    // These four come out of the salary, so together they never take off more
    // than the salary itself.
    double salaryLeft = grossSalary;
    double fromSalary(double amount) {
      final double counted = min(amount, salaryLeft);
      salaryLeft -= counted;
      return counted;
    }

    final double stdDeduction = fromSalary(oldStandardDeduction);
    final double dedProfessionalTax = fromSalary(min(professionalTax, 2500));
    final double dedHra = fromSalary(hraExemption);
    final double dedEmployer = fromSalary(min(employerNps, basicPay * employerNpsOld));

    double dedRent = rent * rentAllowance;
    // Interest on the home someone lives in is held to 2,00,000. Interest on a
    // rented-out home is not, but the loss from both can't take more than
    // 2,00,000 off other income.
    double dedOwnHome = min(homeLoanInterest, 200000);
    double dedRentedHome = rentedHomeInterest;
    final double loss = dedOwnHome + dedRentedHome - (rent - dedRent);
    if (loss > houseLossLimit) {
      final double over = loss - houseLossLimit;
      final double fromRented = min(over, dedRentedHome);
      dedRentedHome -= fromRented;
      dedOwnHome -= over - fromRented;
    }

    // 80G and 80E have no fixed upper cap — user enters eligible amount directly
    final List<TaxLine> all = [
      TaxLine('Standard deduction', stdDeduction),
      TaxLine('Professional tax', dedProfessionalTax),
      TaxLine('HRA exemption', dedHra),
      TaxLine('Employer’s NPS', dedEmployer),
      TaxLine('30% of rent', dedRent),
      TaxLine('Loan interest, rented home', dedRentedHome),
      TaxLine('Home loan interest', dedOwnHome),
      TaxLine('Investments', min(deduction80C, 150000)),
      TaxLine('Health insurance', min(deduction80D, healthLimit)),
      TaxLine('Your own NPS', min(deductionNPS, 50000)),
      TaxLine('Donations', deduction80G),
      TaxLine('Education loan interest', deduction80E),
      TaxLine('Savings interest', min(deduction80TTA, savingsLimit)),
    ];
    final List<TaxLine> lines = [for (final l in all) if (l.amount > 0 || l == all.first) l];
    double totalDeductions = lines.fold(0.0, (s, l) => s + l.amount);
    double taxableIncome = _roundToTen(max(grossIncome - totalDeductions, 0));
    final List<TaxSlab> slabs = oldSlabsFor(age);

    double taxBeforeRebate = _calculateSlabTax(taxableIncome, slabs);

    // Section 156(1): rebate up to 12,500 if taxable income <= 5,00,000.
    // The old regime has no marginal relief above that.
    double rebate = 0;
    if (taxableIncome <= oldRebateLimit) {
      rebate = min(taxBeforeRebate, oldRebateMax);
    }

    double taxAfterRebate = max(taxBeforeRebate - rebate, 0);
    double surcharge = _calculateSurcharge(taxAfterRebate, taxableIncome, slabs);
    double cess = (taxAfterRebate + surcharge) * 0.04;
    double totalTax = _roundToTen(taxAfterRebate + surcharge + cess);

    return TaxResult(
      lines: lines,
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
