import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../engine/health.dart';
import '../services/analytics_service.dart';
import '../services/premium_manager.dart';
import '../services/sharing.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../widgets/premium_gate.dart';
import '../widgets/premium_nudge_sheet.dart';
import '../widgets/shared_widgets.dart';

class FinancialHealthScoreScreen extends StatefulWidget {
  const FinancialHealthScoreScreen({Key? key}) : super(key: key);

  @override
  State<FinancialHealthScoreScreen> createState() => _FinancialHealthScoreScreenState();
}

class _FinancialHealthScoreScreenState extends State<FinancialHealthScoreScreen> {
  // Nothing is made up: every figure starts empty.
  double _income = 0, _expenses = 0, _emi = 0, _investments = 0, _emergency = 0;
  bool _health = false, _life = false, _newRegime = true, _investmentsUsed = false;
  Timer? _offer;

  bool get _ready => _income > 0 && _expenses > 0;

  HealthScore get _score => HealthScore.of(
      income: _income,
      expenses: _expenses,
      emi: _emi,
      investments: _investments,
      emergency: _emergency,
      healthCover: _health,
      lifeCover: _life,
      newRegime: _newRegime,
      investmentsUsed: _investmentsUsed);

  @override
  void dispose() {
    _offer?.cancel();
    super.dispose();
  }

  void _change(VoidCallback f) {
    setState(f);
    _offer?.cancel();
    if (_ready && !PremiumManager.isPremium) {
      _offer = Timer(const Duration(seconds: 8), () {
        if (!mounted || _score.total >= 70) return;
        PremiumNudgeSheet.showIfEligible(context,
            nudgeId: 'health_score_low',
            headline: 'See what is holding your score back',
            body: 'Your score is ${_score.total} out of 100. Premium shows the marks for each of the six parts, and what would raise them.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _score;
    Widget money(String label, double value, double max, ValueChanged<double> set, {double step = 1000, String? helper}) =>
        SliderCard(
            label: label,
            value: value,
            min: 0,
            max: max,
            step: step,
            typedMax: 10000000000,
            format: (v) => v == 0 ? 'None' : formatRupee(v),
            helper: helper,
            onChanged: (v) => _change(() => set(v)));

    return CalcPage(
      title: 'Financial Health Score',
      results: !_ready
          ? null
          : () => {
                'Score': '${s.total} out of 100',
                'Rating': s.rating,
                'Monthly income': formatRupee(_income),
                'Monthly expenses': formatRupee(_expenses),
                'Monthly EMIs': formatRupee(_emi),
                'Monthly investments': formatRupee(_investments),
                'Emergency savings': formatRupee(_emergency),
                'Health insurance': _health ? 'Yes' : 'No',
                'Life insurance': _life ? 'Yes' : 'No',
                'Tax regime': _newRegime ? 'New' : 'Old',
                if (!_newRegime) 'Full investment deduction': _investmentsUsed ? 'Yes' : 'No',
                // The marks for each part belong to Premium, as they do on the page.
                if (PremiumManager.isPremium)
                  for (final p in s.parts) p.name: '${p.marks} of ${p.outOf}',
              },
      children: [
        if (_ready)
          _Gauge(score: s)
        else
          const InfoNote('Enter your monthly income and expenses to see your score out of 100. Add the rest to make it right.'),
        for (final w in _ready ? s.warnings : const <String>[]) InfoNote(w, tone: Tone.warn),
        money('Monthly income', _income, 1000000, (v) => _income = v, helper: 'What reaches your bank account.'),
        money('Monthly expenses', _expenses, 500000, (v) => _expenses = v, helper: 'Without EMIs and investments.'),
        money('Monthly EMIs', _emi, 200000, (v) => _emi = v, step: 500),
        money('Monthly investments', _investments, 200000, (v) => _investments = v,
            step: 500, helper: 'SIP, PPF, NPS and so on.'),
        money('Emergency savings', _emergency, 5000000, (v) => _emergency = v,
            step: 10000, helper: 'Money you could take out within a few days.'),
        SwitchRow(label: 'I have health insurance', value: _health, onChanged: (v) => _change(() => _health = v)),
        SwitchRow(label: 'I have life insurance or a term plan', value: _life, onChanged: (v) => _change(() => _life = v)),
        ChoiceBar(
            title: 'Your tax regime',
            labels: const ['New Regime', 'Old Regime'],
            selected: _newRegime ? 0 : 1,
            onChanged: (i) => _change(() => _newRegime = i == 0)),
        if (!_newRegime)
          SwitchRow(
              label: 'I use the full ₹1,50,000 investment deduction',
              note: 'Section 123, was 80C.',
              value: _investmentsUsed,
              onChanged: (v) => _change(() => _investmentsUsed = v)),
        if (_ready) ...[
          OutlinedButton.icon(
              onPressed: () {
                AnalyticsService.logHealthScoreShared(s.total);
                shareText('My financial health score is ${s.total} out of 100: ${s.rating}.\n\nCheck yours with ${AppInfo.name}');
              },
              icon: const Icon(Icons.share_rounded),
              label: Text('Share my score, ${s.total} out of 100')),
          PremiumGate(
            featureName: 'What makes up your score',
            description: 'Your marks for each of the six parts, and what would raise them.',
            child: _Breakdown(score: s),
          ),
        ],
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  final HealthScore score;
  const _Gauge({required this.score});

  @override
  Widget build(BuildContext context) {
    final Color tone = score.total >= 70
        ? AppPalette.onHeaderGood
        : (score.total >= 50 ? AppPalette.onHeaderWarn : AppPalette.onHeaderBad);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: context.colors.headerGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        const Text('Your score', style: TextStyle(color: AppPalette.onHeaderMuted, fontSize: 14)),
        FitText('${score.total}',
            style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900, height: 1.15)),
        const Text('out of 100', style: TextStyle(color: AppPalette.onHeaderMuted, fontSize: 14)),
        const SizedBox(height: 10),
        Text(score.rating, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: score.total / 100, minHeight: 10, color: tone, backgroundColor: Colors.white.withValues(alpha: 0.2)),
          ),
        ),
      ]),
    );
  }
}

class _Breakdown extends StatelessWidget {
  final HealthScore score;
  const _Breakdown({required this.score});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CardTitle('What makes up your score'),
        const SizedBox(height: 10),
        for (final p in score.parts) ...[
          DetailRow(label: p.name, note: p.detail, value: '${p.marks} of ${p.outOf}', isBold: true),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
                value: p.marks / p.outOf,
                minHeight: 6,
                color: p.marks >= p.outOf * 0.8 ? c.success : (p.marks >= p.outOf * 0.5 ? c.warning : c.danger),
                backgroundColor: c.neutralSoft),
          ),
          const SizedBox(height: 8),
        ],
        if (score.tips.isNotEmpty) ...[
          const SizedBox(height: 8),
          const CardTitle('What would raise it most'),
          const SizedBox(height: 8),
          for (int i = 0; i < score.tips.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${i + 1}. ${score.tips[i]}', style: TextStyle(fontSize: 14, height: 1.45, color: c.textMed)),
            ),
        ],
      ]),
    );
  }
}
