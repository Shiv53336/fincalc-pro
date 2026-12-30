import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/analytics_service.dart';
import '../services/messenger.dart';
import '../services/premium_manager.dart';
import '../services/scenario_storage.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

class CompareScenariosScreen extends StatefulWidget {
  const CompareScenariosScreen({Key? key}) : super(key: key);

  @override
  State<CompareScenariosScreen> createState() => _CompareScenariosScreenState();
}

class _CompareScenariosScreenState extends State<CompareScenariosScreen> {
  List<ScenarioData>? _all;

  /// Ids of the ones ticked, in the order they were ticked. Two at most.
  final List<String> _picked = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await ScenarioStorage.loadAll();
    if (mounted) setState(() => _all = list);
  }

  Future<void> _delete(ScenarioData s) async {
    await ScenarioStorage.delete(s.id);
    _picked.remove(s.id);
    await _load();
    showMessage('Deleted “${s.name}”.');
  }

  void _toggle(ScenarioData s) => setState(() {
        if (_picked.remove(s.id)) return;
        if (_picked.length == 2) _picked.removeAt(0);
        _picked.add(s.id);
        if (_picked.length == 2) AnalyticsService.logScenarioCompared();
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = _all;
    if (all == null) {
      return Scaffold(
          appBar: AppBar(title: const Text('Save & Compare')), body: const Center(child: CircularProgressIndicator()));
    }
    final chosen = [
      for (final id in _picked) ...all.where((s) => s.id == id),
    ];

    return CalcPage(title: 'Save & Compare', ad: false, children: [
      if (all.isEmpty)
        AppCard(
          child: Column(children: [
            Icon(Icons.bookmark_add_outlined, size: 48, color: c.accent),
            const SizedBox(height: 12),
            Text('Nothing saved yet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
            const SizedBox(height: 6),
            Text('Open any calculator and tap the bookmark at the top right to save its result here.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.45, color: c.textMed)),
          ]),
        )
      else ...[
        Text(
            all.length == 1
                ? 'Save one more calculation to compare the two.'
                : 'Tick two calculations to see them side by side.',
            style: TextStyle(fontSize: 14, color: c.textMed)),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            type: MaterialType.transparency,
            child: Column(children: [
              for (final s in all)
                Row(children: [
                  Expanded(
                    child: CheckboxListTile(
                      value: _picked.contains(s.id),
                      onChanged: (_) => _toggle(s),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.only(left: 8),
                      title: Text(s.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                      subtitle: Text(
                          '${s.name.startsWith(s.calculator) ? '' : '${s.calculator}, '}saved on ${s.savedAt.day}/${s.savedAt.month}/${s.savedAt.year}',
                          style: TextStyle(fontSize: 13, color: c.textLight)),
                    ),
                  ),
                  IconButton(
                      onPressed: () => _delete(s),
                      icon: Icon(Icons.delete_outline_rounded, color: c.textMed),
                      tooltip: 'Delete ${s.name}'),
                ]),
            ]),
          ),
        ),
        if (chosen.isNotEmpty) _Comparison(chosen),
      ],
      ValueListenableBuilder(
        valueListenable: PremiumManager.notifier,
        builder: (context, premium, _) => premium
            ? const SizedBox.shrink()
            : const InfoNote('Free: 1 saved calculation. Premium keeps as many as you like, so that you can compare two.'),
      ),
    ]);
  }
}

/// One saved result, or two side by side.
class _Comparison extends StatelessWidget {
  final List<ScenarioData> chosen;
  const _Comparison(this.chosen);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keys = <String>{for (final s in chosen) ...s.results.keys};
    Widget cell(String text, TextStyle style) => Expanded(
        child: text.length <= 18
            ? FitText(text, alignment: Alignment.centerLeft, style: style)
            : Text(text, style: style));

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: c.headerStart,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            for (final s in chosen)
              Expanded(
                  child: Text(s.name,
                      style: const TextStyle(color: AppPalette.onHeader, fontSize: 14, fontWeight: FontWeight.w700))),
          ]),
        ),
        for (final (i, key) in keys.indexed)
          Container(
            color: i.isEven ? c.card : c.bg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(key, style: TextStyle(fontSize: 13, color: c.textLight)),
              const SizedBox(height: 2),
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                for (final s in chosen)
                  cell(s.results[key] ?? '–', TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.text)),
              ]),
            ]),
          ),
      ]),
    );
  }
}
