import 'package:fincalc_pro/utils/formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Indian commas and the rupee sign', () {
    expect(formatIndian(1250000), '12,50,000');
    expect(formatIndian(999), '999');
    expect(formatIndian(123456789012), '1,23,45,67,89,012');
    expect(formatRupee(-1500), '-₹1,500');
    expect(formatRupee(-0.3), '₹0', reason: 'never -₹0');
    expect(formatRupeePaise(83.9), '₹83.90');
    expect(formatRupeePaise(123456.789), '₹1,23,456.79');
  });
  test('short amounts, also at the edges', () {
    expect(formatShortIndian(12500000), '₹1.25 Cr');
    expect(formatShortIndian(9999999), '₹1.00 Cr', reason: 'not ₹100.00 L');
    expect(formatShortIndian(99999), '₹1.00 L', reason: 'not ₹100.0 K');
    expect(formatShortIndian(150000), '₹1.50 L');
    expect(formatShortIndian(45000), '₹45.0 K');
    expect(formatShortIndian(850), '₹850');
    expect(formatShortIndian(-150000), '-₹1.50 L');
  });
  test('percent, years and months', () {
    expect(formatPercent(8.35), '8.35%');
    expect(formatPercent(7), '7%');
    expect(formatYears(1), '1 year');
    expect(formatMonths(1), '1 month');
    expect(formatMonths(22), '1 year 10 months');
    expect(formatMonths(240), '20 years');
  });
  test('reads amounts the way people write them', () {
    const right = {
      '12,00,000': 1200000.0, '₹1,50,000': 150000.0, 'Rs. 25,000/-': 25000.0, '1.5 lakh': 150000.0, '2 cr': 20000000.0,
      '50k': 50000.0, ' 45 000 ': 45000.0, '1234.56': 1234.56, 'INR 700 only': 700.0,
    };
    right.forEach((text, v) => expect(parseAmount(text), closeTo(v, 0.001), reason: text));
    for (final bad in ['', 'abc', '-500', '12-13', '1.2.3']) {
      expect(parseAmount(bad), isNull, reason: bad);
    }
  });

  group('typing in a box', () {
    String? said;
    String after(String old, String now, {bool paise = false}) {
      said = null;
      return IndianAmountFormatter(paise: paise, onProblem: (p) => said = p)
          .formatEditUpdate(TextEditingValue(text: old), TextEditingValue(text: now, selection: TextSelection.collapsed(offset: now.length)))
          .text;
    }

    test('adds commas', () => expect(after('12,345', '12,3456'), '1,23,456'));
    test('pasted ₹1,50,000 stays ₹1,50,000', () => expect(after('', '₹1,50,000'), '1,50,000'));
    test('pasted 25,000/- is not below zero', () => expect(after('', 'Rs. 25,000/-'), '25,000'));
    test('pasted 1,234.56 is not read as 1,23,456', () => expect(after('', '1,234.56'), '1,235'));
    test('typed paise keep their dot, so that 833333.33 stays 8,33,333.33', () {
      String text = '';
      for (final key in '833333.337'.split('')) {
        text = after(text, '$text$key');
      }
      expect(text, '8,33,333.33');
      expect(parseRupees(text), 833333);
      expect(parseRupees('99.5'), 100);
      expect(parseRupees('9,99,99,99,99,999.99'), maxAmount);
      expect(parseRupees('.'), isNull);
    });
    test('words typed letter by letter are refused, never read as another amount', () {
      for (final words in ['15 lakh', '15lakh', '15l', '2 crore', '2cr', '15k', '15 LAKH', '1.5 lakh', '20,000 only']) {
        String text = '';
        bool told = false;
        for (final key in words.split('')) {
          text = after(text, '$text$key');
          told = told || said == numbersOnlyMessage;
        }
        final String digits = RegExp(r'^[\d,.]+').stringMatch(words)!;
        expect(text, digits, reason: words);
        expect(told, isTrue, reason: words);
      }
      // Typed in the middle, too.
      expect(after('15,00,000', '15,0k0,000'), '15,00,000');
    });
    test('words that arrive whole are read', () {
      expect(after('', '15 lakh'), '15,00,000');
      expect(after('15', '15 lakh'), '15,00,000');
      expect(after('1,50,000', '15 lakh'), '15,00,000');
      expect(after('5', '2 crore'), '2,00,00,000');
    });
    test('paise where they are allowed', () => expect(after('99', '99.5', paise: true), '99.5'));
    test('minus is refused with a reason', () {
      expect(after('', '-5000'), '');
      expect(said, contains('below zero'));
    });
    test('words are refused with a reason', () {
      expect(after('100', 'hello there'), '100');
      expect(said, isNotNull);
    });
    test('too long is refused with a reason', () {
      expect(after('1,11,11,11,11,111', '1,11,11,11,11,1111'), '1,11,11,11,11,111');
      expect(said, maxAmountMessage);
    });
    test('zeros in front go away', () => expect(after('0', '05'), '5'));
    test('the cursor stays where the person was typing', () {
      final v = IndianAmountFormatter().formatEditUpdate(
          const TextEditingValue(text: '12,345', selection: TextSelection.collapsed(offset: 2)),
          const TextEditingValue(text: '129,345', selection: TextSelection.collapsed(offset: 3)));
      expect(v.text, '1,29,345');
      expect(v.selection.end, 4);
    });
  });
}
