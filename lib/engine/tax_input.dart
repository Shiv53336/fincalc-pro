import 'dart:math';
import '../utils/formatters.dart';
import 'tax_engine.dart';

/// Everything someone types on the income tax form, so that the result, the
/// tips and the PDF all work from the same figures.
class TaxInput {
  final AgeGroup age;

  // Income
  final double salary, other, savingsInterest, rent, rentedHomeInterest;

  // Part of the salary
  final double employerNps, basicPay;

  // Old Regime only
  final double professionalTax, hra, investments, healthFamily, healthParents, ownNps, homeLoan, donations, educationLoan;
  final bool parentOver60;

  const TaxInput({
    this.age = AgeGroup.below60,
    this.salary = 0,
    this.other = 0,
    this.savingsInterest = 0,
    this.rent = 0,
    this.rentedHomeInterest = 0,
    this.employerNps = 0,
    this.basicPay = 0,
    this.professionalTax = 0,
    this.hra = 0,
    this.investments = 0,
    this.healthFamily = 0,
    this.healthParents = 0,
    this.parentOver60 = false,
    this.ownNps = 0,
    this.homeLoan = 0,
    this.donations = 0,
    this.educationLoan = 0,
  });

  static const double investmentsLimit = 150000;
  static const double ownNpsLimit = 50000;
  static const double homeLoanLimit = 200000;
  static const double professionalTaxLimit = 2500;

  bool get senior => age != AgeGroup.below60;

  /// Section 126: ₹25,000 for the family and ₹25,000 for parents, and ₹50,000
  /// for either when someone in it is 60 or over.
  double get healthFamilyLimit => senior ? 50000 : 25000;
  double get healthParentsLimit => parentOver60 ? 50000 : 25000;

  /// Section 153: from 60, interest on fixed deposits counts too.
  double get savingsLimit => senior ? 50000 : 10000;

  double get income => salary + other + savingsInterest + rent;

  /// What was typed, leaving out the empty boxes, for a saved calculation.
  Map<String, String> get typed {
    final amounts = {
      'Salary': salary,
      'Other income': other,
      'Savings interest': savingsInterest,
      'Rent received': rent,
      'Loan interest, rented-out home': rentedHomeInterest,
      'Employer’s NPS': employerNps,
      'Basic pay': basicPay,
      'Investments (section 123)': investments,
      'Health insurance, family': healthFamily,
      'Health insurance, parents': healthParents,
      'Your own NPS': ownNps,
      'Home loan interest': homeLoan,
      'HRA exemption': hra,
      'Professional tax': professionalTax,
      'Donations': donations,
      'Education loan interest': educationLoan,
    };
    return {
      'Age': switch (age) { AgeGroup.below60 => 'Below 60', AgeGroup.from60 => '60 to 79', AgeGroup.from80 => '80 or more' },
      if (parentOver60) 'A parent is 60 or older': 'Yes',
      for (final e in amounts.entries)
        if (e.value > 0) e.key: formatRupee(e.value),
    };
  }

  bool get hasOldRegimeDeductions =>
      professionalTax + hra + investments + healthFamily + healthParents + ownNps + homeLoan + donations + educationLoan >
      0;

  double get _health => min(healthFamily, healthFamilyLimit) + min(healthParents, healthParentsLimit);

  TaxResult get newRegime => TaxEngine.calculateNewRegime(
        grossSalary: salary,
        otherIncome: other + savingsInterest,
        rent: rent,
        rentedHomeInterest: rentedHomeInterest,
        employerNps: employerNps,
        basicPay: basicPay,
      );

  TaxResult get oldRegime => TaxEngine.calculateOldRegime(
        grossSalary: salary,
        otherIncome: other + savingsInterest,
        rent: rent,
        rentedHomeInterest: rentedHomeInterest,
        employerNps: employerNps,
        basicPay: basicPay,
        professionalTax: professionalTax,
        hraExemption: hra,
        deduction80C: investments,
        deduction80D: _health,
        healthLimit: healthFamilyLimit + healthParentsLimit,
        deductionNPS: ownNps,
        homeLoanInterest: homeLoan,
        deduction80G: donations,
        deduction80E: educationLoan,
        deduction80TTA: savingsInterest,
        savingsLimit: savingsLimit,
        age: age,
      );

  TaxInput copyWith({double? investments, double? healthFamily, double? healthParents, bool? parentOver60, double? ownNps, double? homeLoan}) =>
      TaxInput(
        age: age,
        salary: salary,
        other: other,
        savingsInterest: savingsInterest,
        rent: rent,
        rentedHomeInterest: rentedHomeInterest,
        employerNps: employerNps,
        basicPay: basicPay,
        professionalTax: professionalTax,
        hra: hra,
        investments: investments ?? this.investments,
        healthFamily: healthFamily ?? this.healthFamily,
        healthParents: healthParents ?? this.healthParents,
        parentOver60: parentOver60 ?? this.parentOver60,
        ownNps: ownNps ?? this.ownNps,
        homeLoan: homeLoan ?? this.homeLoan,
        donations: donations,
        educationLoan: educationLoan,
      );
}

class TaxTip {
  final String title, detail;

  /// What this tip takes off the Old Regime tax, after the tips before it.
  final double saving;
  const TaxTip(this.title, this.detail, this.saving);
}

/// Which Old Regime deductions are still open, and whether using them would
/// beat what the person would pay anyway.
class TaxTips {
  final TaxResult newRegime, oldNow, oldWithAll;
  final List<TaxTip> tips;
  const TaxTips._(this.newRegime, this.oldNow, this.oldWithAll, this.tips);

  double get bestNow => min(newRegime.totalTax, oldNow.totalTax);

  /// The real saving: against the cheaper regime as things stand, not against
  /// the Old Regime with nothing in it.
  double get saving => max(bestNow - oldWithAll.totalTax, 0);

  /// Which regime costs less today, with nothing added.
  bool get oldIsBest => oldNow.totalTax < newRegime.totalTax;
  bool get same => oldNow.totalTax == newRegime.totalTax;

  factory TaxTips.of(TaxInput input) {
    final TaxResult now = input.oldRegime;
    final List<TaxTip> tips = [];
    TaxInput so = input;
    double tax = now.totalTax;
    void tryTip(TaxInput next, String title, String detail) {
      final double after = next.oldRegime.totalTax;
      if (tax - after > 0) tips.add(TaxTip(title, detail, tax - after));
      so = next;
      tax = after;
    }

    String left(double typed, double limit) => typed > 0 ? 'You have used ₹${_k(typed)} of ₹${_k(limit)}. ' : '';

    if (input.investments < TaxInput.investmentsLimit) {
      tryTip(so.copyWith(investments: TaxInput.investmentsLimit), 'Investments up to ₹1.5 lakh',
          '${left(input.investments, TaxInput.investmentsLimit)}PPF, ELSS, your own PF, life insurance and more. Section 123 (was 80C).');
    }
    // An amount typed for parents tells us their age. Otherwise allow for 60 or over.
    final bool parentMayBe60 = input.parentOver60 || input.healthParents == 0;
    final double parentsLimit = parentMayBe60 ? 50000 : 25000;
    if (input.healthFamily < input.healthFamilyLimit || input.healthParents < parentsLimit) {
      tryTip(so.copyWith(healthFamily: input.healthFamilyLimit, healthParents: parentsLimit, parentOver60: parentMayBe60), 'Health insurance',
          'Up to ₹${_k(input.healthFamilyLimit)} for your own family, and up to ₹50,000 more for a parent of 60 or over (₹25,000 if both are younger). Section 126 (was 80D).');
    }
    if (input.ownNps < TaxInput.ownNpsLimit) {
      tryTip(so.copyWith(ownNps: TaxInput.ownNpsLimit), 'NPS, up to ₹50,000 of your own',
          '${left(input.ownNps, TaxInput.ownNpsLimit)}On top of the ₹1.5 lakh above. Section 124 (was 80CCD(1B)).');
    }
    if (input.homeLoan < TaxInput.homeLoanLimit) {
      tryTip(so.copyWith(homeLoan: TaxInput.homeLoanLimit), 'Home loan interest, up to ₹2 lakh',
          '${left(input.homeLoan, TaxInput.homeLoanLimit)}Only if you have a home loan. Section 22 (was 24b).');
    }
    return TaxTips._(input.newRegime, now, so.oldRegime, tips);
  }

  static String _k(double v) => formatIndian(v);
}
