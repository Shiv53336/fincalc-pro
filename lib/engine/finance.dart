import 'dart:math';

/// The sums behind every calculator except income tax (see tax_engine.dart).
/// Plain functions with no screens in them, so that each one can be tested.
/// Rates are yearly and in percent. Periods are in months unless a name says
/// years.
class Finance {
  // ─── Growth ─────────────────────────────────────────────────

  /// Value of a fixed amount paid in at the start of every month (SIP, NPS).
  static double sip(double monthly, double rate, int months) {
    final double r = rate / 1200;
    if (months <= 0) return 0;
    if (r == 0) return monthly * months;
    return monthly * (pow(1 + r, months) - 1) / r * (1 + r);
  }

  /// Value of a single investment growing at a yearly rate.
  static double lumpSum(double amount, double rate, int months) =>
      amount * pow(1 + rate / 100, months / 12).toDouble();

  /// Bank fixed deposit: interest is added every quarter, and a last part
  /// quarter earns simple interest.
  static double fixedDeposit(double amount, double rate, int months) {
    final int quarters = months ~/ 3;
    return amount * pow(1 + rate / 400, quarters) * (1 + rate / 100 * (months % 3) / 12);
  }

  /// Recurring deposit, with interest added every quarter. Each deposit earns
  /// for exactly the months it is there. This is the banks' formula, and it
  /// gives the Post Office's own table (₹100 at 6.7% for 60 months: ₹7,136.58).
  static double recurringDeposit(double monthly, double rate, int months) {
    double total = 0;
    for (int left = 1; left <= months; left++) {
      total += monthly * pow(1 + rate / 400, left / 3);
    }
    return total;
  }

  static double inflated(double cost, double rate, int years) => cost * pow(1 + rate / 100, years).toDouble();

  /// Balance at the end of each year when a deposit goes in at the start of the
  /// year (PPF, Sukanya Samriddhi).
  static List<double> yearlyDeposits(double deposit, double rate, {required int depositYears, required int years}) {
    final List<double> out = [];
    double balance = 0;
    for (int y = 1; y <= years; y++) {
      balance = (balance + (y <= depositYears ? deposit : 0)) * (1 + rate / 100);
      out.add(balance);
    }
    return out;
  }

  // ─── Sukanya Samriddhi ──────────────────────────────────────

  static const int ssyDepositYears = 15;

  /// The account matures 21 years after it was opened, whatever the girl's age.
  static const int ssyYears = 21;

  // ─── Loans ──────────────────────────────────────────────────

  static double emi(double loan, double rate, int months) {
    if (months <= 0) return 0;
    final double r = rate / 1200;
    if (r == 0) return loan / months;
    final double f = pow(1 + r, months).toDouble();
    return loan * r * f / (f - 1);
  }

  /// The loan that an EMI pays off.
  static double loanFor(double emi, double rate, int months) {
    final double r = rate / 1200;
    if (r == 0) return emi * months;
    final double f = pow(1 + r, months).toDouble();
    return emi * (f - 1) / (r * f);
  }

  // ─── Provident fund ─────────────────────────────────────────

  /// Wage limit for PF and pension contributions, from 17 September 2026.
  static const double pfWageLimit = 25000;

  /// The part of the employer's 12% that goes to the pension scheme, in whole
  /// rupees. The rest of the 12% goes into PF.
  static double pensionShare(double basic, {bool hasPension = true}) =>
      hasPension ? (min(basic, pfWageLimit) * 0.0833 + 1e-6).roundToDouble() : 0;

  /// PF balance. Interest is worked out every month on the opening balance and
  /// added once, at the end of the year.
  static double providentFund({
    required double monthly,
    required double rate,
    required int years,
    double opening = 0,
  }) {
    double balance = opening;
    for (int y = 0; y < years; y++) {
      double interest = 0, running = balance;
      for (int m = 0; m < 12; m++) {
        interest += running * rate / 1200;
        running += monthly;
      }
      balance = running + interest;
    }
    return balance;
  }

  // ─── Gratuity ───────────────────────────────────────────────

  /// The most an employer has to pay by law, and the most that is tax-free.
  static const double gratuityLimit = 2000000;

  /// Years that count. For staff covered by the law, more than six months makes
  /// a full year. For others only full years count.
  static int gratuityYears(int months, {required bool covered}) =>
      months ~/ 12 + (covered && months % 12 > 6 ? 1 : 0);

  static double gratuity(double basic, int years, {required bool covered}) => basic * 15 * years / (covered ? 26 : 30);
}

// ─── Systematic withdrawal ────────────────────────────────────

class SwpYear {
  final int year;
  final double withdrawn, balance;
  const SwpYear(this.year, this.withdrawn, this.balance);
}

class SwpResult {
  final double balance, withdrawn, earned;
  final bool runsOut;

  /// Months in which money was taken out. The last one may be a part payment.
  final int months;
  final List<SwpYear> years;
  const SwpResult(this.balance, this.withdrawn, this.earned, this.runsOut, this.months, this.years);

  factory SwpResult.of({required double corpus, required double monthly, required double rate, required int years}) {
    double balance = corpus, withdrawn = 0, earned = 0, yearOut = 0;
    int month = 0;
    final List<SwpYear> rows = [];
    while (month < years * 12 && balance > 0.005) {
      month++;
      final double interest = balance * rate / 1200;
      earned += interest;
      final double out = min(monthly, balance + interest);
      balance += interest - out;
      if (balance < 0.005) balance = 0;
      withdrawn += out;
      yearOut += out;
      if (month % 12 == 0 || month == years * 12 || balance == 0) {
        rows.add(SwpYear((month / 12).ceil(), yearOut, balance));
        yearOut = 0;
      }
    }
    return SwpResult(balance, withdrawn, earned, balance == 0, month, rows);
  }
}

// ─── Loan prepayment ──────────────────────────────────────────

enum PrepaymentType { oneTime, yearly, monthly }

class PrepaymentRow {
  final String label;
  final double payment, interest, balance;
  const PrepaymentRow(this.label, this.payment, this.interest, this.balance);
}

class PrepaymentResult {
  final double emi, interestWithout, interestWith;
  final int originalMonths, newMonths;

  /// The first twelve months one by one, then one row for each year.
  final List<PrepaymentRow> monthRows, yearRows;

  const PrepaymentResult({
    required this.emi,
    required this.interestWithout,
    required this.interestWith,
    required this.originalMonths,
    required this.newMonths,
    required this.monthRows,
    required this.yearRows,
  });

  double get interestSaved => max(interestWithout - interestWith, 0);
  int get monthsSaved => max(originalMonths - newMonths, 0);

  factory PrepaymentResult.of({
    required double loan,
    required double rate,
    required int years,
    required double extra,
    required PrepaymentType type,
    int inYear = 1,
  }) {
    final int months = years * 12;
    final double emi = Finance.emi(loan, rate, months);
    double balance = loan, interestPaid = 0, yearPaid = 0, yearInterest = 0;
    int month = 0;
    final List<PrepaymentRow> monthRows = [], yearRows = [];

    while (balance > 0 && month < months) {
      month++;
      final double interest = balance * rate / 1200;
      final double due = balance + interest;
      double paid = month == months ? due : min(emi, due);
      final bool now = switch (type) {
        PrepaymentType.oneTime => month == inYear * 12,
        PrepaymentType.yearly => month % 12 == 0,
        PrepaymentType.monthly => true,
      };
      if (now) paid += min(extra, due - paid);
      balance = due - paid;
      if (balance < 0.005) balance = 0; // less than a paisa is nothing left to pay
      interestPaid += interest;
      yearPaid += paid;
      yearInterest += interest;
      if (month <= 12) {
        monthRows.add(PrepaymentRow('$month', paid, interest, balance));
      }
      if (month % 12 == 0 || balance == 0) {
        if (month > 12) yearRows.add(PrepaymentRow('Year ${(month / 12).ceil()}', yearPaid, yearInterest, balance));
        yearPaid = 0;
        yearInterest = 0;
      }
    }

    return PrepaymentResult(
      emi: emi,
      interestWithout: max(emi * months - loan, 0),
      interestWith: interestPaid,
      originalMonths: months,
      newMonths: month,
      monthRows: monthRows,
      yearRows: yearRows,
    );
  }
}

// ─── Goals ────────────────────────────────────────────────────

class GoalPlan {
  /// What the goal will cost when the time comes.
  final double target;

  /// Either of these reaches the target: every month, or once today.
  final double monthly, once;
  const GoalPlan(this.target, this.monthly, this.once);

  factory GoalPlan.of({required double cost, required int years, required double rate, required double inflation}) {
    final double target = Finance.inflated(cost, inflation, years);
    return GoalPlan(
      target,
      target / Finance.sip(1, rate, years * 12),
      target / pow(1 + rate / 100, years),
    );
  }
}

// ─── NPS ──────────────────────────────────────────────────────

class NpsPlan {
  /// Up to this much, all of it can be taken in cash. The second limit is for
  /// leaving early.
  static const double smallCorpus = 800000, smallCorpusEarly = 500000;

  /// The part of the corpus that is tax-free when taken in cash.
  static const double taxFreePart = 60;

  final double corpus, invested, taxFreeCash, taxableCash, pensionCorpus;
  const NpsPlan(this.corpus, this.invested, this.taxFreeCash, this.taxableCash, this.pensionCorpus);

  /// Whether leaving at [age] is early (regulations 3 and 4 of PFRDA's exit
  /// rules, as changed on 16 December 2025). Before 60, people outside
  /// government jobs need 15 years in NPS. Government staff leave early
  /// whenever they go before their job retires them.
  static bool isEarly({required int age, required int years, required bool government}) =>
      age < 60 && (government || years < 15);

  /// The least that has to buy a pension, in percent of the corpus.
  static double minPension(double corpus, {required bool government, bool early = false}) {
    if (corpus <= (early ? smallCorpusEarly : smallCorpus)) return 0;
    return early ? 80 : (government ? 40 : 20);
  }

  double monthlyPension(double annuityRate) => pensionCorpus * annuityRate / 1200;

  factory NpsPlan.of({required double monthly, required double rate, required int years, required double pensionPercent}) {
    final double corpus = Finance.sip(monthly, rate, years * 12);
    final double cash = corpus * (1 - pensionPercent / 100);
    final double free = min(cash, corpus * taxFreePart / 100);
    return NpsPlan(corpus, monthly * years * 12, free, cash - free, corpus - cash);
  }
}

// ─── GST ──────────────────────────────────────────────────────

class GstBill {
  final double base, tax, total;
  const GstBill(this.base, this.tax, this.total);

  /// The centre and the state each take the same amount.
  double get half => _paise(tax / 2);

  /// The tiny addend keeps 2.525, stored as 2.52499999, from losing its paisa.
  static double _paise(double v) => (v * 100 + 1e-6).roundToDouble() / 100;

  /// [split] is for a sale within one state: CGST and SGST are the same rate on
  /// the same amount, so one is rounded and used for both.
  factory GstBill.of(double amount, double rate, {required bool includesTax, required bool split}) {
    final double exact = includesTax ? amount * rate / (100 + rate) : amount * rate / 100;
    final double tax = split ? _paise(_paise(exact / 2) * 2) : _paise(exact);
    return includesTax
        ? GstBill(_paise(amount - tax), tax, _paise(amount))
        : GstBill(_paise(amount), tax, _paise(amount + tax));
  }
}

// ─── HRA ──────────────────────────────────────────────────────

/// The exempt part of house rent allowance (Rule 279). Yearly amounts, and the
/// pay includes dearness allowance when it counts for retirement benefits.
double hraExempt({required double pay, required double hra, required double rent, required bool metro}) =>
    max(0, [hra, rent - 0.10 * pay, (metro ? 0.50 : 0.40) * pay].reduce(min)).toDouble();

// ─── ELSS ─────────────────────────────────────────────────────

/// Tax on selling equity funds in one go: 12.5% plus 4% cess on the profit
/// above ₹1,25,000 (section 198).
double equityGainsTax(double profit) => max(profit - 125000, 0) * 0.125 * 1.04;

// ─── How much loan someone can carry ──────────────────────────

class Affordability {
  final double left, byIncome, byLeftover, safeEmi, maxLoan, shareNow, shareAfter;
  const Affordability(
      this.left, this.byIncome, this.byLeftover, this.safeEmi, this.maxLoan, this.shareNow, this.shareAfter);

  /// The person already pays more than 40% of the salary in EMIs.
  bool get overLimit => shareNow > 40;

  factory Affordability.of({
    required double salary,
    required double expenses,
    required double emis,
    required double rate,
    required int months,
  }) {
    final double left = salary - expenses - emis; // below zero when they are short
    final double byIncome = max(salary * 0.40 - emis, 0);
    final double byLeftover = max(left, 0) * 0.50;
    final double safe = min(byIncome, byLeftover);
    return Affordability(left, byIncome, byLeftover, safe, Finance.loanFor(safe, rate, months), emis / salary * 100,
        (emis + safe) / salary * 100);
  }
}
