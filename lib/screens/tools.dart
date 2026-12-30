import 'package:flutter/material.dart';
import '../engine/tax_engine.dart';
import 'affordability_calculator.dart';
import 'compare_screen.dart';
import 'cost_of_delay.dart';
import 'elss_calculator.dart';
import 'emi_calculator.dart';
import 'epf_calculator.dart';
import 'fd_calculator.dart';
import 'fd_vs_sip.dart';
import 'goal_planner.dart';
import 'gratuity_calculator.dart';
import 'gst_calculator.dart';
import 'health_score.dart';
import 'hra_calculator.dart';
import 'income_tax_screen.dart';
import 'inflation_calculator.dart';
import 'lump_sum_calculator.dart';
import 'nps_calculator.dart';
import 'ppf_calculator.dart';
import 'prepayment_calculator.dart';
import 'rd_calculator.dart';
import 'salary_calculator.dart';
import 'sip_calculator.dart';
import 'smart_optimizer_screen.dart';
import 'ssy_calculator.dart';
import 'swp_calculator.dart';

enum ToolTint { accent, success, warning, danger, purple, gold }

class Tool {
  final IconData icon;
  final String name, about;
  final ToolTint tint;
  final WidgetBuilder open;

  /// Part of it is only for Premium.
  final bool pro;
  const Tool(this.icon, this.name, this.about, this.tint, this.open, {this.pro = false});
}

/// Everything on Home, in the order it is shown. The number of tools the app
/// says it has is counted from here.
final Tool taxTips = Tool(Icons.auto_awesome_rounded, 'Smart Tax Optimiser', 'See whether tax-saving steps would help you',
    ToolTint.gold, (_) => const SmartTaxOptimiserScreen());

final List<Tool> quickTools = [
  Tool(Icons.receipt_long_rounded, 'Income Tax', TaxEngine.fyLabel, ToolTint.accent, (_) => const IncomeTaxInputScreen()),
  Tool(Icons.show_chart_rounded, 'SIP Calculator', 'Mutual fund returns', ToolTint.success, (_) => const SipCalculatorScreen()),
  Tool(Icons.home_work_rounded, 'EMI Calculator', 'Home, car, personal', ToolTint.warning, (_) => const EmiCalculatorScreen()),
  Tool(Icons.apartment_rounded, 'HRA Exemption', 'Tax benefit on rent', ToolTint.purple, (_) => const HraCalculatorScreen()),
];

final List<(String, List<Tool>)> toolGroups = [
  ('Investment Planning', [
    Tool(Icons.savings_rounded, 'FD Calculator', 'Fixed deposit returns', ToolTint.accent, (_) => const FdCalculatorScreen()),
    Tool(Icons.trending_up_rounded, 'Lump Sum Calculator', 'One-time investment', ToolTint.success, (_) => const LumpSumCalculatorScreen()),
    Tool(Icons.account_balance_rounded, 'PPF Calculator', 'Tax-free growth over 15 years or more', ToolTint.purple, (_) => const PpfCalculatorScreen()),
    Tool(Icons.elderly_rounded, 'NPS Calculator', 'Retirement pension planning', ToolTint.warning, (_) => const NpsCalculatorScreen()),
  ]),
  ('Employment & Salary', [
    Tool(Icons.work_rounded, 'Salary Calculator', 'CTC to monthly take-home', ToolTint.accent, (_) => const SalaryCalculatorScreen()),
    Tool(Icons.account_balance_wallet_rounded, 'EPF Calculator', 'Provident fund growth', ToolTint.success, (_) => const EpfCalculatorScreen()),
    Tool(Icons.card_giftcard_rounded, 'Gratuity Calculator', 'What long service earns you', ToolTint.gold, (_) => const GratuityCalculatorScreen()),
  ]),
  ('Tax-Saving & Govt Schemes', [
    Tool(Icons.child_care_rounded, 'SSY Calculator', 'Sukanya Samriddhi, for a daughter', ToolTint.purple, (_) => const SsyCalculatorScreen()),
    Tool(Icons.lock_clock_rounded, 'ELSS Calculator', '3-year lock-in, Old Regime tax saving', ToolTint.success, (_) => const ElssCalculatorScreen()),
  ]),
  ('Smart Investment Tools', [
    Tool(Icons.compare_rounded, 'FD vs SIP', 'See which grows more', ToolTint.accent, (_) => const FdVsSipScreen()),
    Tool(Icons.timer_off_rounded, 'Cost of Delay', 'What waiting to start a SIP costs', ToolTint.danger, (_) => const CostOfDelayScreen()),
    Tool(Icons.trending_down_rounded, 'SWP Calculator', 'Regular withdrawals from savings', ToolTint.warning, (_) => const SwpCalculatorScreen()),
    Tool(Icons.event_repeat_rounded, 'RD Calculator', 'Recurring deposit returns', ToolTint.gold, (_) => const RdCalculatorScreen()),
  ]),
  ('Financial Awareness', [
    Tool(Icons.shopping_basket_rounded, 'Inflation Calculator', 'What things will cost later', ToolTint.danger, (_) => const InflationCalculatorScreen()),
    Tool(Icons.speed_rounded, 'EMI Affordability', 'How much loan can you afford?', ToolTint.accent, (_) => const AffordabilityCalculatorScreen()),
  ]),
  ('Business & GST', [
    Tool(Icons.receipt_rounded, 'GST Calculator', 'CGST, SGST and IGST', ToolTint.danger, (_) => const GstCalculatorScreen()),
  ]),
  ('Planning Tools', [
    Tool(Icons.fast_forward_rounded, 'Loan Prepayment', 'What paying early saves', ToolTint.gold, (_) => const PrepaymentCalculatorScreen(), pro: true),
    Tool(Icons.flag_rounded, 'Goal Planner', 'Monthly SIP for a goal', ToolTint.accent, (_) => const GoalPlannerScreen(), pro: true),
    Tool(Icons.favorite_rounded, 'Financial Health Score', 'Your score out of 100', ToolTint.success, (_) => const FinancialHealthScoreScreen(), pro: true),
    Tool(Icons.compare_arrows_rounded, 'Save & Compare', 'Two saved calculations side by side', ToolTint.purple, (_) => const CompareScenariosScreen(), pro: true),
  ]),
];

List<Tool> get allTools => [taxTips, ...quickTools, for (final (_, tools) in toolGroups) ...tools];

int get toolCount => allTools.length;
