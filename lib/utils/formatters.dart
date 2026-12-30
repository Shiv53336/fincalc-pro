import 'dart:math';
import 'package:flutter/services.dart';

/// Formats a number in the Indian comma system: 12,50,000
String formatIndian(double value) {
  if (!value.isFinite) return '0';
  final String digits = value.abs().toStringAsFixed(0);
  final String grouped = _group(digits);
  return value < 0 && digits != '0' ? '-$grouped' : grouped;
}

String _group(String digits) {
  if (digits.length <= 3) return digits;
  final String last3 = digits.substring(digits.length - 3);
  String rest = digits.substring(0, digits.length - 3);
  String result = '';
  while (rest.length > 2) {
    result = ',${rest.substring(rest.length - 2)}$result';
    rest = rest.substring(0, rest.length - 2);
  }
  return '$rest$result,$last3';
}

/// ₹12,50,000
String formatRupee(double value) {
  final String s = formatIndian(value);
  return s.startsWith('-') ? '-₹${s.substring(1)}' : '₹$s';
}

/// - ₹1,500, for a line that is taken off. Nothing taken off is ₹0.
String formatLess(double value) => value.round() == 0 ? '₹0' : '- ${formatRupee(value)}';

/// ₹83.90, for amounts where paise matter
String formatRupeePaise(double value) {
  final String fixed = value.abs().toStringAsFixed(2);
  final int dot = fixed.indexOf('.');
  final String sign = value < 0 && double.parse(fixed) != 0 ? '-' : '';
  return '$sign₹${_group(fixed.substring(0, dot))}${fixed.substring(dot)}';
}

/// Short Indian notation: ₹45.0 K, ₹1.25 L, ₹3.40 Cr
String formatShortIndian(double value) {
  final double v = value.abs();
  final String sign = value < 0 && v >= 0.5 ? '-' : '';
  // The limits sit where rounding would otherwise give "100.00 L" or "100.0 K".
  if (v >= 10000000 - 500) return '$sign₹${_shortNumber(v / 10000000)} Cr';
  if (v >= 100000 - 50) return '$sign₹${(v / 100000).toStringAsFixed(2)} L';
  if (v >= 999.5) return '$sign₹${(v / 1000).toStringAsFixed(1)} K';
  return '$sign₹${v.toStringAsFixed(0)}';
}

String _shortNumber(double crore) {
  final String fixed = crore.toStringAsFixed(2);
  final int dot = fixed.indexOf('.');
  return '${_group(fixed.substring(0, dot))}${fixed.substring(dot)}';
}

/// 8.5%, 8.35%, 7%: never more than two decimals, and never rounded further
String formatPercent(double value) => '${trimNumber(value)}%';

/// 8.50 becomes 8.5, and 7.00 becomes 7
String trimNumber(double value) {
  String s = value.toStringAsFixed(2);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
}

String formatYears(num years) => years == 1 ? '1 year' : '${trimNumber(years.toDouble())} years';

/// 22 becomes "1 year 10 months"
String formatMonths(int months) {
  final int y = months ~/ 12, m = months % 12;
  final String mm = m == 1 ? '1 month' : '$m months';
  if (y == 0) return mm;
  return m == 0 ? formatYears(y) : '${formatYears(y)} $mm';
}

/// The largest amount any box takes: ₹99,999 crore and a bit (12 digits).
const double maxAmount = 999999999999;
const String maxAmountMessage = 'The largest amount this box takes is ₹99,999 crore.';

/// Reads an amount the way people write it: "12,00,000", "₹1,50,000",
/// "Rs. 25,000/-", "1.5 lakh". Returns null when it isn't an amount, or is
/// below zero.
double? parseAmount(String input) {
  String s = input.trim().toLowerCase();
  if (s.isEmpty) return null;
  s = s.replaceFirst(RegExp(r'/\s*[-–—=]\s*$'), '');
  s = s.replaceAll(RegExp(r'₹|rs\.?|inr|rupees?|only|[,\s\u00a0\u202f_]'), '');
  double unit = 1;
  final m = RegExp(r'(crores?|cr|lakhs?|lacs?|l|k)\.?$').firstMatch(s);
  if (m != null) {
    final u = m.group(1)!;
    unit = u.startsWith('cr') ? 10000000 : (u.startsWith('l') ? 100000 : 1000);
    s = s.substring(0, m.start);
  }
  if (!RegExp(r'^(\d+\.?\d*|\.\d+)$').hasMatch(s)) return null;
  return double.parse(s) * unit;
}

const String numbersOnlyMessage = 'Type numbers only. 15 lakh is 15,00,000.';

/// The part of [now] that wasn't in [before].
String _added(String before, String now) {
  int start = 0, end = 0;
  final int most = min(before.length, now.length);
  while (start < most && before[start] == now[start]) {
    start++;
  }
  while (end < most - start && before[before.length - 1 - end] == now[now.length - 1 - end]) {
    end++;
  }
  return now.substring(start, now.length - end);
}

/// The amount in a box that counts whole rupees.
double? parseRupees(String input) {
  final double? v = parseAmount(input);
  return v == null ? null : min(v.roundToDouble(), maxAmount);
}

/// Adds Indian commas while someone types, reads pasted amounts such as
/// "₹1,50,000" or "25,000/-", and keeps out anything that isn't an amount.
/// [onProblem] gets a message when something was refused, and null otherwise.
class IndianAmountFormatter extends TextInputFormatter {
  final bool paise;
  final void Function(String? problem)? onProblem;
  IndianAmountFormatter({this.paise = false, this.onProblem});

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    TextEditingValue refuse(String problem) {
      onProblem?.call(problem);
      return oldValue;
    }

    String raw = newValue.text;
    if (raw.trim().isEmpty) {
      onProblem?.call(null);
      return const TextEditingValue();
    }
    final String added = _added(oldValue.text, raw);
    final bool typed = added.length <= 1;
    final String withoutEnding = raw.trim().replaceFirst(RegExp(r'/\s*[-–—=]\s*$'), '');
    if (RegExp(r'[-−–—]').hasMatch(withoutEnding)) return refuse('Amounts can’t be below zero.');

    // A word is read only when it arrives whole. Letter by letter "15 lakh" would
    // be 15 l, which is 15,00,000, and then 15,00,000 k.
    if (typed && RegExp(r'[^\d,.\s₹]').hasMatch(added)) return refuse(numbersOnlyMessage);

    if (!RegExp(r'^[\d,.]*$').hasMatch(raw)) {
      final double? v = parseAmount(raw);
      if (v == null) return typed ? oldValue : refuse('That isn’t an amount. Type numbers only.');
      raw = trimNumber(v);
      newValue = TextEditingValue(text: raw, selection: TextSelection.collapsed(offset: raw.length));
    }

    String clean = raw.replaceAll(',', '');
    if ('.'.allMatches(clean).length > 1) return oldValue;
    int dot = clean.indexOf('.');
    String whole = dot < 0 ? clean : clean.substring(0, dot);
    String part = dot < 0 ? '' : clean.substring(dot + 1);
    if (dot >= 0 && !paise) {
      // These boxes count whole rupees. A pasted 1,234.56 becomes 1,235 at once.
      // While typing the dot has to stay, or 1234.56 would turn into 1,23,456;
      // the box rounds it when the person leaves it.
      if (!typed) {
        whole = (double.tryParse(clean) ?? 0).toStringAsFixed(0);
        dot = -1;
      }
    }
    whole = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (whole.length > 12) return refuse(maxAmountMessage);
    if (part.length > 2) part = part.substring(0, 2);

    final String text = '${_group(whole)}${dot >= 0 ? '.$part' : ''}';
    onProblem?.call(null);

    // Keep the cursor after the same digit as before.
    final int end = min(max(newValue.selection.end, 0), raw.length);
    final int digitsAfter = raw.substring(end).replaceAll(RegExp(r'[^\d.]'), '').length;
    int offset = text.length;
    for (int seen = 0; offset > 0 && seen < digitsAfter; offset--) {
      if (text[offset - 1] != ',') seen++;
    }
    // Before the comma, not after it, so that backspace takes off a digit.
    if (offset > 0 && text[offset - 1] == ',') offset--;
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}
