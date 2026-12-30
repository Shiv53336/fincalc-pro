import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../engine/finance.dart';
import '../services/analytics_service.dart';
import '../services/goal_storage.dart';
import '../services/messenger.dart';
import '../services/premium_manager.dart';
import '../utils/formatters.dart';
import '../widgets/calc_page.dart';
import '../utils/once.dart';
import '../widgets/premium_gate.dart';
import '../widgets/premium_nudge_sheet.dart';
import '../widgets/shared_widgets.dart';

class _GoalType {
  final String name;
  final IconData icon;
  final double cost;
  const _GoalType(this.name, this.icon, this.cost);
}

const _types = [
  _GoalType('House', Icons.home_rounded, 5000000),
  _GoalType('Car', Icons.directions_car_rounded, 1500000),
  _GoalType('Child’s education', Icons.school_rounded, 3000000),
  _GoalType('Retirement', Icons.beach_access_rounded, 30000000),
  _GoalType('Wedding', Icons.celebration_rounded, 2000000),
  _GoalType('Emergency fund', Icons.shield_rounded, 600000),
  _GoalType('Something else', Icons.star_rounded, 1000000),
];

class GoalPlannerScreen extends StatefulWidget {
  const GoalPlannerScreen({Key? key}) : super(key: key);

  @override
  State<GoalPlannerScreen> createState() => _GoalPlannerScreenState();
}

class _GoalPlannerScreenState extends State<GoalPlannerScreen> {
  int _type = 0;
  double _cost = _types[0].cost, _years = 10, _rate = 12, _inflation = 6;
  List<SavedGoal> _saved = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await GoalStorage.loadAll();
    if (mounted) setState(() => _saved = all);
  }

  Future<void> _save() => once('save goal', _saveGoal);

  Future<void> _saveGoal() async {
    final String type = _types[_type].name;
    // A second tap, or the same figures again, would only make a copy.
    if ((await GoalStorage.loadAll()).any((g) =>
        g.type == type && g.cost == _cost && g.years == _years.round() && g.rate == _rate && g.inflation == _inflation)) {
      return showMessage('This goal is saved already. It’s in the list below.');
    }
    if (!mounted) return;
    if (!GoalStorage.canSave(_saved.length)) {
      return PremiumNudgeSheet.show(context,
          headline: 'Your free goal is saved already',
          body: 'Premium keeps as many goals as you like. Or delete the saved one to make room.');
    }
    final ok = await GoalStorage.save(SavedGoal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      cost: _cost,
      years: _years.round(),
      rate: _rate,
      inflation: _inflation,
    ));
    await AnalyticsService.logGoalSaved(type);
    await _load();
    showMessage(ok ? 'Goal saved. It’s in the list below.' : 'Couldn’t save this goal. Please try again.');
  }

  void _show(SavedGoal g) {
    final int i = _types.indexWhere((t) => t.name == g.type);
    setState(() {
      _type = i < 0 ? _types.length - 1 : i;
      _cost = g.cost;
      _years = g.years.toDouble();
      _rate = g.rate;
      _inflation = g.inflation;
    });
    showMessage('Showing your ${g.type.toLowerCase()} goal.');
  }

  Future<void> _delete(SavedGoal g) async {
    await GoalStorage.delete(g.id);
    await _load();
    showMessage('Goal deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final int years = _years.round();
    final plan = GoalPlan.of(cost: _cost, years: years, rate: _rate, inflation: _inflation);

    return CalcPage(
      title: 'Goal Planner',
      children: [
        _TypePicker(
            selected: _type,
            onChanged: (i) => setState(() {
                  _type = i;
                  _cost = _types[i].cost;
                })),
        ResultCard(
          title: 'Monthly SIP for this goal',
          value: formatRupee(plan.monthly),
          note: '${_types[_type].name}, in ${formatYears(years)}',
          stats: [
            Stat('It will cost', formatRupee(plan.target), Tone.warn),
            Stat('Or invest once today', formatRupee(plan.once)),
          ],
        ),
        SliderCard(
            label: 'What it costs today',
            value: _cost,
            min: 100000,
            max: 50000000,
            step: 10000,
            typedMin: 1,
            typedMax: 10000000000,
            onChanged: (v) => setState(() => _cost = v)),
        SliderCard(
            label: 'Time period',
            kind: SliderKind.years,
            value: _years,
            min: 1,
            max: 40,
            onChanged: (v) => setState(() => _years = v)),
        SliderCard(
            label: 'Expected return (a year)',
            kind: SliderKind.percent,
            value: _rate,
            min: 4,
            max: 20,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _rate = v)),
        SliderCard(
            label: 'Inflation (a year)',
            kind: SliderKind.percent,
            value: _inflation,
            min: 2,
            max: 12,
            step: 0.1,
            typedMin: 0,
            typedMax: 50,
            onChanged: (v) => setState(() => _inflation = v)),
        ValueListenableBuilder(
          valueListenable: PremiumManager.notifier,
          builder: (context, premium, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
            ElevatedButton.icon(
                onPressed: _save, icon: const Icon(Icons.bookmark_add_rounded), label: const Text('Save this goal')),
            if (!premium)
              Text(
                  _saved.isEmpty ? 'Free: 1 saved goal.' : 'Your free goal is saved. Premium keeps as many as you like.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.textLight)),
          ]),
        ),
        if (_saved.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: CardTitle('Your goals')),
              for (final g in _saved) _GoalRow(g, onTap: () => _show(g), onDelete: () => _delete(g)),
            ]),
          ),
        PremiumGate(
          featureName: 'Yearly table for this goal',
          description: 'What you will have paid in, and what it will be worth, at the end of every year.',
          child: TableCard(title: 'Year by year', columns: const ['Year', 'Paid in', 'Worth'], rows: [
            for (int y = 1; y <= years; y++)
              TableRowData(
                  ['$y', formatRupee(plan.monthly * y * 12), formatRupee(Finance.sip(plan.monthly, _rate, y * 12))]),
          ]),
        ),
        const InfoNote('Money goes in at the start of each month. An estimate: market returns are not fixed, and tax on the profit is not taken off.'),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  final SavedGoal goal;
  final VoidCallback onTap, onDelete;
  const _GoalRow(this.goal, {required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = GoalPlan.of(cost: goal.cost, years: goal.years, rate: goal.rate, inflation: goal.inflation);
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        onTap: onTap,
        title: Text('${goal.type}, ${formatRupee(goal.cost)}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
        subtitle: Text('In ${formatYears(goal.years)}: ${formatRupee(plan.monthly)} a month',
            style: TextStyle(fontSize: 13, color: c.textLight)),
        trailing: IconButton(
            onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded), tooltip: 'Delete this goal'),
      ),
    );
  }
}

class _TypePicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _TypePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (int i = 0; i < _types.length; i++)
        Semantics(
          button: true,
          selected: i == selected,
          inMutuallyExclusiveGroup: true,
          child: Material(
            color: i == selected ? AppPalette.button : c.card,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: i == selected ? AppPalette.button : c.border)),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(i),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_types[i].icon, size: 20, color: i == selected ? AppPalette.onButton : c.accent),
                  const SizedBox(width: 8),
                  Flexible(
                      child: Text(_types[i].name,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: i == selected ? AppPalette.onButton : c.text))),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}
