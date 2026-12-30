import 'dart:math';

class HealthPart {
  final String name, detail, tip;
  final int marks, outOf;
  const HealthPart(this.name, this.marks, this.outOf, this.detail, this.tip);
}

/// Six parts that add up to 100.
class HealthScore {
  final List<HealthPart> parts;

  /// Figures that can't all be true together.
  final List<String> warnings;
  const HealthScore(this.parts, this.warnings);

  int get total => parts.fold(0, (s, p) => s + p.marks);

  String get rating => total >= 90
      ? 'Excellent'
      : total >= 70
          ? 'Good'
          : total >= 50
              ? 'Needs work'
              : 'At risk';

  /// The three weakest parts that can still gain marks.
  List<String> get tips => (parts.where((p) => p.marks < p.outOf).toList()
        ..sort((a, b) => (a.marks / a.outOf).compareTo(b.marks / b.outOf)))
      .take(3)
      .map((p) => p.tip)
      .toList();

  static int _marks(double value, List<(double, int)> steps) {
    for (final (from, marks) in steps) {
      if (value >= from) return marks;
    }
    return 0;
  }

  factory HealthScore.of({
    required double income,
    required double expenses,
    required double emi,
    required double investments,
    required double emergency,
    required bool healthCover,
    required bool lifeCover,
    required bool newRegime,
    required bool investmentsUsed,
  }) {
    final double left = income - expenses - emi;
    final double saved = income > 0 ? left / income * 100 : 0;
    final double emiShare = income > 0 ? emi / income * 100 : (emi > 0 ? 100 : 0);
    // Only money that is there can be invested.
    final double invested = min(investments, max(left, 0));
    final double investShare = income > 0 ? invested / income * 100 : 0;
    final double spend = expenses + emi;
    final double months = spend > 0 ? emergency / spend : 0;
    final int covers = (healthCover ? 1 : 0) + (lifeCover ? 1 : 0);

    String pc(double v) => '${v.toStringAsFixed(1)}%';

    return HealthScore([
      HealthPart(
          'Savings',
          left <= 0 ? 0 : _marks(saved, const [(30, 25), (20, 18), (10, 10), (0, 5)]),
          25,
          left < 0 ? 'you spend more than you earn' : '${pc(saved)} of income left',
          'Aim to keep at least 30% of your income after expenses and EMIs.'),
      HealthPart(
          'EMIs',
          emiShare <= 20 ? 20 : (emiShare <= 30 ? 15 : (emiShare <= 40 ? 8 : (emiShare <= 50 ? 3 : 0))),
          20,
          '${pc(emiShare)} of income',
          emiShare > 30
              ? 'Bring your EMIs below 30% of income, and then to 20%. Paying a loan early helps.'
              : 'Bring your EMIs to 20% of income or less for full marks.'),
      HealthPart('Investments', _marks(investShare, const [(20, 20), (15, 15), (10, 10), (5, 5)]), 20,
          '${pc(investShare)} of income', 'Aim to invest at least 20% of your income, for example through a SIP, PPF or NPS.'),
      HealthPart('Emergency savings', _marks(months, const [(6, 15), (3, 8), (1, 4)]), 15,
          '${months.toStringAsFixed(1)} months of spending', 'Build up 6 months of expenses and EMIs that you can take out quickly.'),
      HealthPart(
          'Insurance',
          covers * 5,
          10,
          covers == 2 ? 'health and life' : (healthCover ? 'health only' : (lifeCover ? 'life only' : 'none')),
          healthCover
              ? 'Get a term life plan if anyone depends on your income.'
              : lifeCover
                  ? 'Get health insurance, with cover of at least ₹5 lakh.'
                  : 'Get health insurance, and a term life plan if anyone depends on your income.'),
      newRegime
          ? const HealthPart('Tax', 10, 10, 'New Regime, nothing more to do', '')
          : HealthPart('Tax', investmentsUsed ? 10 : 0, 10, investmentsUsed ? 'deduction used' : 'deduction not used',
              'You chose the Old Regime. Use its ₹1,50,000 investment deduction, or check whether the New Regime costs you less.'),
    ], [
      if (left < 0) 'Your expenses and EMIs add up to more than your income. Check the figures.',
      if (left >= 0 && investments > left + 0.5)
        'You invest more than is left after expenses and EMIs. Only what is left counts here.',
    ]);
  }
}
