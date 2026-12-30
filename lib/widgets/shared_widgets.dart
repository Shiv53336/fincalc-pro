import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../utils/formatters.dart';

/// How much larger than normal the phone's text is set.
double textScaleOf(BuildContext context) => MediaQuery.textScalerOf(context).scale(14) / 14;

/// One line that shrinks to fit, so that an amount never breaks in two.
class FitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Alignment alignment;
  const FitText(this.text, {Key? key, required this.style, this.alignment = Alignment.center}) : super(key: key);

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(text, style: style, maxLines: 1, softWrap: false),
      );
}

/// White card with a thin border, used for every block on the screens.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  const AppCard({Key? key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.borderColor})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: color ?? context.colors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor ?? context.colors.borderLight),
        ),
        // Drawn again on top, because coloured rows reach into the corners.
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor ?? context.colors.borderLight),
        ),
        child: child,
      );
}

class CardTitle extends StatelessWidget {
  final String text;
  const CardTitle(this.text, {Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) => Semantics(
      header: true,
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.colors.text)));
}

// ─── Typing amounts ───────────────────────────────────────────

/// Box for an amount in rupees. Puts in the commas, reads pasted amounts, and
/// says under the box what is wrong or which part counts.
class AmountField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint, helper, error;

  /// Only this much counts. The box says so when more is typed.
  final double? limit;
  final bool paise;
  final ValueChanged<double>? onChanged;
  const AmountField(
      {Key? key,
      required this.controller,
      required this.label,
      this.hint,
      this.helper,
      this.error,
      this.limit,
      this.paise = false,
      this.onChanged})
      : super(key: key);

  /// The amount in the box in whole rupees, or 0 when it is empty. Only a box
  /// that takes [paise] keeps them.
  static double valueOf(TextEditingController c, {bool paise = false}) =>
      (paise ? parseAmount(c.text) : parseRupees(c.text)) ?? 0;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  String? _problem;

  void _onProblem(String? problem) {
    if (problem == _problem) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _problem = problem);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Shows the whole rupees that were counted, once the person leaves the box.
  void _tidy(bool typing) {
    if (typing || widget.paise || !widget.controller.text.contains('.')) return;
    final double? v = parseRupees(widget.controller.text);
    widget.controller.text = v == null ? '' : formatIndian(v);
  }

  @override
  Widget build(BuildContext context) => Focus(
      canRequestFocus: false, skipTraversal: true, includeSemantics: false, onFocusChange: _tidy, child: _box(context));

  Widget _box(BuildContext context) {
    final c = context.colors;
    // With large text a name can take three lines, more than the box holds.
    final bool above = textScaleOf(context) > 1.2;
    final Widget box = ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final double? limit = widget.limit;
        final bool over = limit != null && AmountField.valueOf(widget.controller) > limit;
        return TextField(
          controller: widget.controller,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.paise),
          inputFormatters: [IndianAmountFormatter(paise: widget.paise, onProblem: _onProblem)],
          onChanged: (_) => widget.onChanged?.call(AmountField.valueOf(widget.controller, paise: widget.paise)),
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.text),
          decoration: InputDecoration(
            label: above ? null : Text(widget.label, maxLines: 3),
            // With the name above, a grey example would look like an amount that
            // was typed. The empty box then shows only the ₹ sign.
            hintText: above ? null : widget.hint,
            floatingLabelBehavior: above ? FloatingLabelBehavior.always : null,
            prefixText: '₹ ',
            prefixStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.text),
            errorText: _problem ?? widget.error,
            helper: over
                ? Text('Only ${formatRupee(limit)} counts.',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.warning))
                : widget.helper == null
                    ? null
                    : Text(widget.helper!, style: TextStyle(fontSize: 12, height: 1.4, color: c.textLight)),
          ),
        );
      },
    );
    if (!above) return box;
    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
        Text(widget.label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3, color: c.text)),
        box,
      ]),
    );
  }
}

// ─── Sliders ──────────────────────────────────────────────────

/// What a slider's number is. Decides how it is shown, typed and stepped.
enum SliderKind { rupees, percent, years, age, plain }

/// Slider with its name and value. Dragging moves in round steps; tapping the
/// value lets someone type it, and a typed number is used exactly as it is.
class SliderCard extends StatelessWidget {
  final String label;
  final double value, min, max;
  final SliderKind kind;

  /// The slider moves in steps of this size, or larger for large amounts.
  final double step;

  /// Limits for typing, when they are wider than the slider.
  final double? typedMin, typedMax;

  /// A typed number has to be a multiple of this, with the reason to show.
  final double? multipleOf;
  final String? multipleReason;
  final String Function(double)? format;
  final String? helper;
  final Color? color;
  final ValueChanged<double> onChanged;

  const SliderCard({
    Key? key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.kind = SliderKind.rupees,
    this.step = 1,
    this.typedMin,
    this.typedMax,
    this.multipleOf,
    this.multipleReason,
    this.format,
    this.helper,
    this.color,
  }) : super(key: key);

  int get _decimals => kind == SliderKind.percent ? 2 : 0;

  String show(double v) =>
      format?.call(v) ??
      switch (kind) {
        SliderKind.rupees => formatRupee(v),
        SliderKind.percent => formatPercent(v),
        SliderKind.years || SliderKind.age => formatYears(v),
        SliderKind.plain => trimNumber(v),
      };

  /// Limits are plain numbers, without the words a screen uses for zero.
  String _limits(double low, double high) => switch (kind) {
        SliderKind.rupees => '${formatRupee(low)} to ${formatRupee(high)}',
        SliderKind.percent => '${formatPercent(low)} to ${formatPercent(high)}',
        SliderKind.years => '${trimNumber(low)} to ${formatYears(high)}',
        _ => '${trimNumber(low)} to ${trimNumber(high)}',
      };

  /// The round number nearest to where the slider is.
  double snap(double v) {
    double by = step;
    if (kind == SliderKind.rupees && v >= 1000) {
      // Two figures that change: 2.9 crore, 31 lakh, 45,000.
      by = max_(step, pow(10, (log(v) / ln10 + 1e-9).floor() - 1).toDouble());
      if (by % step != 0) by = (by / step).ceil() * step;
    }
    final double snapped = (v / by).round() * by;
    return double.parse(snapped.clamp(min, max).toStringAsFixed(4));
  }

  static double max_(double a, double b) => a > b ? a : b;

  Future<void> _type(BuildContext context) async {
    final double low = typedMin ?? min, high = typedMax ?? max;
    final double? typed = await showDialog<double>(
      context: context,
      builder: (_) => _NumberDialog(
        title: label,
        initial: value,
        rupees: kind == SliderKind.rupees,
        decimals: _decimals,
        range: 'From ${_limits(low, high)}',
        check: (v) {
          if (v < low || v > high) return 'Enter a number from ${_limits(low, high)}.';
          final m = multipleOf;
          if (m != null && (v / m - (v / m).round()).abs() > 1e-9) return multipleReason ?? 'Enter a multiple of ${show(m)}.';
          return null;
        },
      ),
    );
    if (typed != null && typed != value) onChanged(typed);
  }

  @override
  Widget build(BuildContext context) => LabelledSlider(
        label: label,
        shown: show(value),
        helper: helper,
        color: color,
        position: value.clamp(min, max).toDouble(),
        min: min,
        max: max,
        semantic: (v) => show(snap(v)),
        onTapValue: () => _type(context),
        onChanged: (v) {
          final s = snap(v);
          if (s != value) onChanged(s);
        },
      );
}

/// Slider for a length of time, kept in months. Dragging moves by whole years
/// (or by [stepMonths]); tapping the value lets someone type years and months.
class PeriodCard extends StatelessWidget {
  final String label;
  final int months, minMonths, maxMonths, stepMonths;
  final String? helper;
  final ValueChanged<int> onChanged;
  const PeriodCard(
      {Key? key,
      required this.label,
      required this.months,
      this.minMonths = 1,
      required this.maxMonths,
      this.stepMonths = 12,
      this.helper,
      required this.onChanged})
      : super(key: key);

  Future<void> _type(BuildContext context) async {
    final int? typed = await showDialog<int>(
        context: context,
        builder: (_) => _PeriodDialog(title: label, months: months, min: minMonths, max: maxMonths));
    if (typed != null && typed != months) onChanged(typed);
  }

  int _snap(double v) => ((v / stepMonths).round() * stepMonths).clamp(max(minMonths, min(stepMonths, maxMonths)), maxMonths);

  @override
  Widget build(BuildContext context) => LabelledSlider(
        label: label,
        shown: formatMonths(months),
        helper: helper,
        position: months.clamp(min(stepMonths, months), maxMonths).toDouble(),
        min: min(stepMonths, months).toDouble(),
        max: maxMonths.toDouble(),
        semantic: (v) => formatMonths(_snap(v)),
        onTapValue: () => _type(context),
        onChanged: (v) {
          final s = _snap(v);
          if (s != months) onChanged(s);
        },
      );
}

class LabelledSlider extends StatelessWidget {
  final String label, shown;
  final String? helper;
  final Color? color;
  final double position, min, max;
  final String Function(double) semantic;
  final VoidCallback onTapValue;
  final ValueChanged<double> onChanged;
  const LabelledSlider(
      {Key? key,
      required this.label,
      required this.shown,
      this.helper,
      this.color,
      required this.position,
      required this.min,
      required this.max,
      required this.semantic,
      required this.onTapValue,
      required this.onChanged})
      : super(key: key);

  /// The value in a pill. Tapping it opens the box for typing.
  Widget _value(AppPalette c) => Semantics(
        button: true,
        label: 'Edit $label, $shown',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTapValue,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(8)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                      child: FitText(shown,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.accent))),
                  const SizedBox(width: 6),
                  Icon(Icons.edit, size: 14, color: c.accent),
                ]),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color tint = color ?? c.accent;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, box) {
          final name = ExcludeSemantics(
              child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.textMed)));
          // With large text the value goes under the name.
          if (textScaleOf(context) > 1.4) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.only(top: 6, right: 8), child: name),
              Align(alignment: Alignment.centerRight, child: _value(c)),
            ]);
          }
          return Row(children: [
            Expanded(child: name),
            const SizedBox(width: 8),
            ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.62), child: _value(c)),
          ]);
        }),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: tint,
            inactiveTrackColor: c.border,
            thumbColor: tint,
            trackHeight: 4,
            trackShape: const RoundedRectSliderTrackShape(),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
            overlayColor: tint.withValues(alpha: 0.15),
          ),
          child: MergeSemantics(
            child: Semantics(
              label: label,
              child: Slider(
                value: position,
                min: min,
                max: max > min ? max : min + 1,
                semanticFormatterCallback: (v) => (v - position).abs() < 1e-9 ? shown : semantic(v),
                onChanged: max > min ? onChanged : null,
              ),
            ),
          ),
        ),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, right: 8),
            child: Text(helper!, style: TextStyle(fontSize: 12, height: 1.4, color: c.textLight)),
          ),
      ]),
    );
  }
}

class _NumberDialog extends StatefulWidget {
  final String title, range;
  final double initial;
  final bool rupees;
  final int decimals;
  final String? Function(double) check;
  const _NumberDialog(
      {required this.title,
      required this.range,
      required this.initial,
      required this.rupees,
      required this.decimals,
      required this.check});
  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _ctrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    final text = widget.rupees ? formatIndian(widget.initial) : trimNumber(widget.initial);
    _ctrl = TextEditingController(text: text)..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _ok() {
    final v = widget.rupees ? parseRupees(_ctrl.text) : double.tryParse(_ctrl.text.replaceAll(',', '').replaceAll('%', '').trim());
    String? error;
    if (v == null) {
      error = 'Enter a number.';
    } else if (widget.decimals == 0 && v != v.roundToDouble()) {
      error = 'Enter a whole number.';
    } else if (double.parse(v.toStringAsFixed(widget.decimals)) != v) {
      error = 'Use at most ${widget.decimals} decimals.';
    } else {
      error = widget.check(v);
    }
    if (error != null) return setState(() => _error = error);
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.decimals > 0),
          inputFormatters: widget.rupees ? [IndianAmountFormatter(onProblem: (p) => setState(() => _error = p))] : null,
          onSubmitted: (_) => _ok(),
          decoration: InputDecoration(
              prefixText: widget.rupees ? '₹ ' : null,
              suffixText: widget.decimals > 0 ? '%' : null,
              helperText: widget.range,
              errorText: _error),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: _ok, child: const Text('OK')),
        ],
      );
}

class _PeriodDialog extends StatefulWidget {
  final String title;
  final int months, min, max;
  const _PeriodDialog({required this.title, required this.months, required this.min, required this.max});
  @override
  State<_PeriodDialog> createState() => _PeriodDialogState();
}

class _PeriodDialogState extends State<_PeriodDialog> {
  late final _years = _filled(widget.months ~/ 12);
  late final _months = _filled(widget.months % 12);
  String? _error;

  static TextEditingController _filled(int v) {
    final t = '$v';
    return TextEditingController(text: t)..selection = TextSelection(baseOffset: 0, extentOffset: t.length);
  }

  @override
  void dispose() {
    _years.dispose();
    _months.dispose();
    super.dispose();
  }

  void _ok() {
    final String yText = _years.text.trim().isEmpty ? '0' : _years.text.trim();
    final double? y = double.tryParse(yText);
    final int? m = int.tryParse(_months.text.trim().isEmpty ? '0' : _months.text.trim());
    if (y == null || m == null) return setState(() => _error = 'Enter years and months as numbers.');
    // 1.5 years is 1 year 6 months.
    final double exact = y * 12 + m;
    if ((exact - exact.round()).abs() > 0.05) {
      return setState(() => _error = 'Type part of a year in the months box.');
    }
    final int total = exact.round();
    if (total < widget.min || total > widget.max) {
      return setState(() => _error = 'Enter from ${formatMonths(widget.min)} to ${formatMonths(widget.max)}.');
    }
    Navigator.pop(context, total);
  }

  @override
  Widget build(BuildContext context) {
    Widget box(TextEditingController c, String label, bool first, bool decimal) => TextField(
          controller: c,
          autofocus: first,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(decimal ? r'[\d.]' : r'\d')),
            LengthLimitingTextInputFormatter(5),
          ],
          onSubmitted: (_) => _ok(),
          decoration: InputDecoration(labelText: label),
        );
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Row(children: [
          Expanded(child: box(_years, 'Years', true, true)),
          const SizedBox(width: 12),
          Expanded(child: box(_months, 'Months', false, false)),
        ]),
        Text(_error ?? 'From ${formatMonths(widget.min)} to ${formatMonths(widget.max)}',
            style: TextStyle(
                fontSize: 13,
                fontWeight: _error == null ? FontWeight.w400 : FontWeight.w600,
                color: _error == null ? context.colors.textLight : context.colors.danger)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _ok, child: const Text('OK')),
      ],
    );
  }
}

// ─── Choices ──────────────────────────────────────────────────

/// A row of buttons of which one is chosen. Stacks them when the words don't
/// fit side by side.
class ChoiceBar extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final String? title;
  const ChoiceBar({Key? key, required this.labels, required this.selected, required this.onChanged, this.title})
      : super(key: key);

  static const _style = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);

  bool _fits(BuildContext context, double width) {
    final style = DefaultTextStyle.of(context).style.merge(_style);
    for (final word in labels.expand((l) => l.split(' '))) {
      final p = TextPainter(
          text: TextSpan(text: word, style: style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context))
        ..layout();
      final double w = p.width;
      p.dispose();
      if (w > width - 14) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget option(int i) {
      final bool on = i == selected;
      return Semantics(
        button: true,
        selected: on,
        inMutuallyExclusiveGroup: true,
        child: InkWell(
          onTap: () => onChanged(i),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
                color: on ? AppPalette.button : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Text(labels[i],
                textAlign: TextAlign.center, style: _style.copyWith(color: on ? AppPalette.onButton : c.textMed)),
          ),
        ),
      );
    }

    final bar = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border)),
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(builder: (context, box) {
          final all = [for (int i = 0; i < labels.length; i++) option(i)];
          if (!_fits(context, box.maxWidth / labels.length)) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: all);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [for (final o in all) Expanded(child: o)]);
        }),
      ),
    );
    if (title == null) return bar;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
      const SizedBox(height: 8),
      bar,
    ]);
  }
}

/// A name, a line of explanation and an on/off switch.
class SwitchRow extends StatelessWidget {
  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchRow({Key? key, required this.label, this.note, required this.value, required this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.text)),
          subtitle: note == null ? null : Text(note!, style: TextStyle(fontSize: 12, height: 1.4, color: c.textLight)),
        ),
      ),
    );
  }
}

// ─── Results ──────────────────────────────────────────────────

enum Tone { plain, good, bad, warn }

Color _onHeader(Tone t) => switch (t) {
      Tone.plain => AppPalette.onHeader,
      Tone.good => AppPalette.onHeaderGood,
      Tone.bad => AppPalette.onHeaderBad,
      Tone.warn => AppPalette.onHeaderWarn,
    };

class Stat {
  final String label, value;
  final Tone tone;
  const Stat(this.label, this.value, [this.tone = Tone.plain]);
}

/// The blue card at the top of every calculator: a name, the main answer, a
/// line about it, and a few more figures.
class ResultCard extends StatelessWidget {
  final String title, value;
  final String? note, warning;
  final Tone tone;
  final List<Stat> stats;

  /// Two parts of the total, drawn as a bar.
  final double? barFirst, barSecond;
  final Tone barTone;
  const ResultCard(
      {Key? key,
      required this.title,
      required this.value,
      this.note,
      this.warning,
      this.tone = Tone.plain,
      this.stats = const [],
      this.barFirst,
      this.barSecond,
      this.barTone = Tone.good})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final double scale = textScaleOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(gradient: context.colors.headerGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Text(title,
            textAlign: TextAlign.center, style: const TextStyle(color: AppPalette.onHeaderMuted, fontSize: 14)),
        const SizedBox(height: 4),
        FitText(value, style: TextStyle(color: _onHeader(tone), fontSize: 32, fontWeight: FontWeight.w800)),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(note!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppPalette.onHeaderMuted, fontSize: 13, height: 1.4)),
        ],
        if (warning != null) ...[
          const SizedBox(height: 10),
          Text(warning!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppPalette.onHeaderWarn, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600)),
        ],
        if (barFirst != null && barSecond != null) ...[
          const SizedBox(height: 16),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(children: [
                Expanded(flex: _share(barFirst!), child: Container(height: 10, color: AppPalette.onHeaderMuted)),
                Expanded(flex: _share(barSecond!), child: Container(height: 10, color: _onHeader(barTone))),
              ]),
            ),
          ),
        ],
        if (stats.isNotEmpty) ...[
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            final int columns = max(1, min(stats.length == 4 ? 2 : stats.length, (box.maxWidth / (92 * scale)).floor()));
            final double width = (box.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(spacing: 8, runSpacing: 12, alignment: WrapAlignment.center, children: [
              for (final s in stats)
                SizedBox(
                  width: width,
                  child: Column(children: [
                    Text(s.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppPalette.onHeaderMuted, fontSize: 12, height: 1.3)),
                    const SizedBox(height: 2),
                    FitText(s.value,
                        style: TextStyle(color: _onHeader(s.tone), fontSize: 16, fontWeight: FontWeight.w700)),
                  ]),
                ),
            ]);
          }),
        ],
      ]),
    );
  }

  int _share(double part) {
    final double total = barFirst!.abs() + barSecond!.abs();
    return total <= 0 ? 50 : (part.abs() / total * 100).round().clamp(1, 99);
  }
}

/// A name and its value. With large text the value goes under the name.
class DetailRow extends StatelessWidget {
  final String label, value;
  final String? note;
  final bool isBold;
  final Color? valueColor;
  const DetailRow({Key? key, required this.label, required this.value, this.note, this.isBold = false, this.valueColor})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = Text.rich(TextSpan(
        text: label,
        style: TextStyle(
            fontSize: 14,
            height: 1.35,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            color: isBold ? c.text : c.textMed),
        children: [
          if (note != null)
            TextSpan(text: '  $note', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: c.textLight)),
        ]));
    final amount = FitText(value,
        alignment: Alignment.centerRight,
        style: TextStyle(
            fontSize: 14, fontWeight: isBold ? FontWeight.w700 : FontWeight.w600, color: valueColor ?? c.text));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: textScaleOf(context) > 1.4
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [name, amount])
          : LayoutBuilder(
              builder: (context, box) => Row(children: [
                Expanded(child: name),
                const SizedBox(width: 12),
                ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6), child: amount),
              ]),
            ),
    );
  }
}

class DetailCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const DetailCard({Key? key, required this.title, required this.children}) : super(key: key);
  @override
  Widget build(BuildContext context) => AppCard(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [CardTitle(title), const SizedBox(height: 8), ...children]));
}

/// Small print, at a size people can read.
class InfoNote extends StatelessWidget {
  final String text;
  final Tone tone;
  const InfoNote(this.text, {Key? key, this.tone = Tone.plain}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color back, Color front, IconData icon) = switch (tone) {
      Tone.plain => (c.accentSoft, c.accent, Icons.info_outline_rounded),
      Tone.good => (c.successSoft, c.success, Icons.check_circle_outline_rounded),
      Tone.warn => (c.warningSoft, c.warning, Icons.warning_amber_rounded),
      Tone.bad => (c.dangerSoft, c.danger, Icons.error_outline_rounded),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: front),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.45, color: c.textMed))),
      ]),
    );
  }
}

class TableRowData {
  final List<String> cells;
  final bool highlight;

  /// A line across the whole table, instead of cells.
  final String? divider;
  const TableRowData(this.cells, {this.highlight = false}) : divider = null;
  const TableRowData.line(this.divider)
      : cells = const [],
        highlight = false;
}

/// Table with named columns. The first column is on the left and the rest are
/// amounts on the right, which shrink rather than break.
class TableCard extends StatelessWidget {
  final String title;
  final List<String> columns;
  final List<TableRowData> rows;

  /// The column that matters most, shown in the accent colour.
  final int strong;
  const TableCard({Key? key, required this.title, required this.columns, required this.rows, this.strong = -1})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final int main = strong < 0 ? columns.length - 1 : strong;

    TextStyle style(int i, {bool header = false}) => TextStyle(
          fontSize: 13,
          fontWeight: header || i == main ? FontWeight.w700 : FontWeight.w500,
          color: header ? AppPalette.onHeader : (i == main ? c.accent : c.textMed),
        );

    return LayoutBuilder(builder: (context, box) {
      // How wide each column wants to be, going by its longest cell.
      final scaler = MediaQuery.textScalerOf(context);
      final List<double> wants = [
        for (int i = 0; i < columns.length; i++)
          [
            _width(context, columns[i], style(i, header: true), scaler),
            _width(
                context,
                rows.where((r) => r.divider == null).fold('', (a, r) => r.cells[i].length > a.length ? r.cells[i] : a),
                style(i),
                scaler),
          ].reduce(max) +
              2,
      ];
      const double gap = 10;
      final double room = box.maxWidth - 34 - gap * (columns.length - 1);
      final double all = wants.fold(0, (a, b) => a + b);
      // When it is too wide, every cell shrinks by the same amount.
      final double shrink = min(1, room / all);
      final double spare = max(room - all * shrink, 0) / columns.length;
      // Below this the figures get too small to read, so each row turns into a
      // block with its figures under each other.
      final bool stacked = shrink < 0.72;
      Widget block(List<String> cells) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 2, children: [
            Text(int.tryParse(cells[0]) == null ? cells[0] : '${columns[0]} ${cells[0]}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.text)),
            for (int i = 1; i < cells.length; i++)
              Row(spacing: gap, children: [
                Expanded(child: Text(columns[i], style: TextStyle(fontSize: 13, color: c.textMed))),
                Expanded(flex: 2, child: FitText(cells[i], alignment: Alignment.centerRight, style: style(i))),
              ]),
          ]);

      Widget line(List<String> cells, {bool header = false}) => Row(children: [
            for (int i = 0; i < cells.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Expanded(
                flex: ((wants[i] * shrink + spare) * 100).round(),
                child: FitText(cells[i],
                    alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
                    style: style(i, header: header).copyWith(fontSize: 13 * shrink)),
              ),
            ],
          ]);

      return AppCard(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 12), child: CardTitle(title)),
          if (!stacked)
            Container(
                color: c.headerStart,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: line(columns, header: true)),
          for (int i = 0; i < rows.length; i++)
            Container(
              color: rows[i].highlight
                  ? c.successSoft
                  : (rows[i].divider != null ? c.neutralSoft : (i.isEven ? c.card : c.bg)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: rows[i].divider == null
                  ? (stacked ? block(rows[i].cells) : line(rows[i].cells))
                  : Text(rows[i].divider!,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textMed)),
            ),
        ]),
      );
    });
  }

  static double _width(BuildContext context, String text, TextStyle style, TextScaler scaler) {
    final p = TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: scaler)
      ..layout();
    final double w = p.width;
    p.dispose();
    return w;
  }
}

/// Two buttons side by side, or one above the other when they don't fit.
class ButtonPair extends StatelessWidget {
  final Widget first, second;
  const ButtonPair(this.first, this.second, {Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) => textScaleOf(context) > 1.4
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [first, second])
      : Row(children: [Expanded(child: first), const SizedBox(width: 10), Expanded(child: second)]);
}

/// The gold button used for Premium, with dark text that can be read on it.
class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  const GoldButton({Key? key, required this.label, required this.onPressed, this.busy = false}) : super(key: key);

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: AppPalette.goldFill, foregroundColor: AppPalette.onGold),
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
            : Text(label, textAlign: TextAlign.center),
      );
}
