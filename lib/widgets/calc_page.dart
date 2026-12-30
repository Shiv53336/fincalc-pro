import 'package:flutter/material.dart';
import '../utils/once.dart';
import '../constants/colors.dart';
import '../services/messenger.dart';
import '../services/premium_manager.dart';
import '../services/scenario_storage.dart';
import 'banner_ad_widget.dart';
import 'premium_nudge_sheet.dart';

/// Keeps lines short enough to read on a tablet.
const double pageWidth = 720;

/// The frame every calculator shares: a title, a save button, and blocks one
/// under the other with the same gap between them.
class CalcPage extends StatelessWidget {
  final String title;
  final List<Widget> children;

  /// What to keep when the person taps the bookmark. Null hides the button.
  final Map<String, String> Function()? results;
  final List<Widget> actions;
  final bool ad;
  final ScrollController? controller;
  const CalcPage(
      {Key? key,
      required this.title,
      required this.children,
      this.results,
      this.actions = const [],
      this.ad = true,
      this.controller})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)), actions: [
          if (results != null)
            IconButton(
              icon: const Icon(Icons.bookmark_add_outlined),
              tooltip: 'Save this calculation',
              onPressed: () => saveCalculation(context, calculator: title, results: results!()),
            ),
          ...actions,
        ]),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: pageWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [...children, if (ad) const BannerAdWidget(), const SizedBox(height: 8)],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Asks for a name and keeps the result for Save & Compare.
Future<void> saveCalculation(BuildContext context, {required String calculator, required Map<String, String> results}) =>
    once('save calculation', () => _saveCalculation(context, calculator, results));

Future<void> _saveCalculation(BuildContext context, String calculator, Map<String, String> results) async {
  final saved = await ScenarioStorage.loadAll();
  if (!context.mounted) return;
  if (!PremiumManager.isPremium && saved.length >= ScenarioStorage.freeLimit) {
    return PremiumNudgeSheet.show(
      context,
      headline: 'Your free saved calculation is used',
      body: 'Premium keeps as many as you like, so that you can compare two side by side. '
          'Or delete the saved one under Save & Compare on Home.',
    );
  }
  final int number = saved.where((s) => s.calculator == calculator).length + 1;
  final String? name = await showDialog<String>(
      context: context, builder: (_) => _NameDialog(suggested: number == 1 ? calculator : '$calculator $number'));
  if (name == null) return;
  final ok = await ScenarioStorage.save(ScenarioData(
    id: ScenarioStorage.generateId(),
    name: name,
    calculator: calculator,
    savedAt: DateTime.now(),
    results: results,
  ));
  showMessage(ok ? 'Saved. Find it under Save & Compare on Home.' : 'Couldn’t save this. Please try again.');
}

class _NameDialog extends StatefulWidget {
  final String suggested;
  const _NameDialog({required this.suggested});
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _ctrl = TextEditingController(text: widget.suggested)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.suggested.length);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _ctrl.text.trim().isEmpty ? widget.suggested : _ctrl.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Save this calculation'),
        content: TextField(
            controller: _ctrl,
            autofocus: true,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(labelText: 'Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}

/// Heading between groups of blocks.
class SectionTitle extends StatelessWidget {
  final String text;
  final String? note;
  const SectionTitle(this.text, {Key? key, this.note}) : super(key: key);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(
              header: true,
              child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.colors.text))),
          if (note != null)
            Text(note!, style: TextStyle(fontSize: 13, height: 1.45, color: context.colors.textLight)),
        ]),
      );
}
