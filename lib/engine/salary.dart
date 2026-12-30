import 'dart:math';
import 'finance.dart';
import 'tax_engine.dart';

/// Yearly CTC to monthly take-home, under the New Regime.
class SalaryBreakdown {
  /// Below this monthly pay no professional tax is taken off. The states that
  /// charge it start at different levels, so this is a rough line.
  static const double professionalTaxFrom = 10000;

  /// Employer payments to PF above this are taxed as salary.
  static const double employerPfTaxFree = 750000;

  final double ctc, basic, hra, special, pf, professionalTax, incomeTax;
  const SalaryBreakdown._(this.ctc, this.basic, this.hra, this.special, this.pf, this.professionalTax, this.incomeTax);

  /// What the employer pays out before anything is taken off.
  double get gross => ctc - pf;
  double get deductions => pf + professionalTax + incomeTax;
  double get takeHome => max(gross - deductions, 0);

  /// Pay that PF is worked out on, for a month. Basic is taken as 40% of CTC.
  /// Since 21 November 2025 wages count as at least half of total pay, which
  /// matters up to the PF wage limit.
  static double pfWage(double monthlyCtc, {required bool limited}) {
    final double wage = max(monthlyCtc * 0.40, min(monthlyCtc * 0.50, Finance.pfWageLimit));
    return limited ? min(wage, Finance.pfWageLimit) : wage;
  }

  factory SalaryBreakdown.of(double ctc, {required bool metro, required bool pfLimited, double professionalTax = 0}) {
    final double basic = ctc * 0.40;
    final double hra = basic * (metro ? 0.50 : 0.40);
    final double pf = pfWage(ctc / 12, limited: pfLimited) * 0.12 * 12;
    final double gross = ctc - pf;
    final double pt = gross / 12 < professionalTaxFrom ? 0 : min(professionalTax, 2500);
    final double tax =
        TaxEngine.calculateNewRegime(grossSalary: gross + max(pf - employerPfTaxFree, 0)).totalTax;
    return SalaryBreakdown._(ctc, basic, hra, ctc - basic - hra - pf, pf, pt, tax);
  }
}
