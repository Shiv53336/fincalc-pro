import 'package:fincalc_pro/engine/tax_input.dart';
import 'package:fincalc_pro/screens/tax_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  const salaryBox = 'Annual salary, before tax';

  testWidgets('Income tax screen shows FY 2026-27 and every deduction, with no regime switch', (t) async {
    await setUpPhone(t, height: 5000);
    await openPage(t, 'Income Tax');
    expect(find.text('FY 2026-27'), findsOneWidget);
    expect(find.textContaining('2025-26'), findsNothing);
    expect(find.text('Investments (section 123, was 80C)'), findsOneWidget);
    expect(find.textContaining('are always compared'), findsOneWidget);
    expect(find.textContaining('Actuals'), findsNothing);
  });

  testWidgets('someone with no salary gets an answer', (t) async {
    await setUpPhone(t);
    await openPage(t, 'Income Tax');
    await t.enterText(amountBox('Other income'), '1500000');
    await tapText(t, 'Calculate Tax');
    expect(find.text('₹1,09,200'), findsWidgets);
    expect(find.textContaining('unlock', findRichText: true), findsNothing, reason: 'no pop-up on the result');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('an empty form marks the box and brings it into view', (t) async {
    await setUpPhone(t, height: 640);
    await openPage(t, 'Income Tax');
    await tapText(t, 'Calculate Tax');
    final error = find.text('Enter your salary, or another income below.');
    expect(error, findsOneWidget);
    expect(t.getRect(error).top, inInclusiveRange(56, 640));
    await t.enterText(amountBox(salaryBox), '1200000');
    await t.pumpAndSettle();
    expect(find.text('12,00,000'), findsWidgets, reason: 'commas while typing');
    expect(error, findsNothing);
  });

  testWidgets('pasted amounts, minus amounts and amounts over a limit', (t) async {
    await setUpPhone(t, height: 5000);
    await openPage(t, 'Income Tax');
    await t.enterText(amountBox(salaryBox), '18,00,000');
    await t.enterText(amountBox('Investments (section 123, was 80C)'), '₹1,50,000');
    await t.enterText(amountBox('Health insurance, you and family (s.126, was 80D)'), '25,000/-');
    await t.pump();
    expect(find.text('Only ₹1,50,000 counts.'), findsNothing);
    await t.enterText(amountBox('Other income'), '-200000');
    await t.pumpAndSettle();
    expect(find.text('Amounts can’t be below zero.'), findsOneWidget);
    await tapText(t, 'Calculate Tax');
    expect(find.text('₹2,96,400'), findsWidgets);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(amountBox('Investments (section 123, was 80C)'), '300000');
    await t.pump();
    expect(find.text('Only ₹1,50,000 counts.'), findsOneWidget);
  });

  testWidgets('age, a parent over 60 and the HRA helper reach the tax', (t) async {
    await setUpPhone(t, height: 5000);
    await openPage(t, 'Income Tax');
    await t.enterText(amountBox('Other income'), '800000');
    await tapText(t, '60 to 79');
    await tapText(t, 'Calculate Tax');
    // 8,00,000 with 3,00,000 free: 10,000 + 60,000 = 70,000; with 4% = 72,800.
    expect(find.text('₹72,800'), findsWidgets);
    await t.pageBack();
    await t.pumpAndSettle();
    await tapText(t, 'Work out my HRA exemption');
    await t.enterText(amountBox('Basic + dearness allowance, a month'), '50000');
    await t.enterText(amountBox('HRA you get, a month'), '25000');
    await t.enterText(amountBox('Rent you pay, a month'), '30000');
    await tapText(t, 'Calculate HRA');
    await tapText(t, 'Use this in my tax form');
    expect(find.text('3,00,000'), findsOneWidget);
  });

  testWidgets('tax result: one table, surcharge before cess, and nothing sold', (t) async {
    await setUpPhone(t, height: 5000);
    await openPage(t, 'Income Tax');
    await t.enterText(amountBox(salaryBox), '6075000');
    await tapText(t, 'Calculate Tax');
    final labels = t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? '').toList();
    expect(labels.indexOf('Surcharge'), greaterThan(0));
    expect(labels.indexOf('Surcharge'), lessThan(labels.indexOf('Cess (4%)')));
    expect(find.textContaining('Regime costs you'), findsOneWidget);
    expect(find.textContaining('switching'), findsNothing);
    expect(find.textContaining('has no deductions in it'), findsOneWidget);
    // The same row is at the same height for both regimes, and names are whole.
    expect(find.text('Gross income'), findsOneWidget);
    expect(find.text('Standard deduction'), findsOneWidget);
    await tapText(t, 'Open');
    expect(find.text('Worked out on income of'), findsOneWidget, reason: 'the tips open free');
    expect(find.text('₹60,75,000'), findsWidgets, reason: 'and start from what was typed');
  });

  testWidgets('the same tax in both regimes is called the same', (t) async {
    await setUpPhone(t);
    await openPage(t, 'Income Tax');
    await t.enterText(amountBox(salaryBox), '500000');
    await tapText(t, 'Calculate Tax');
    expect(find.text('Both regimes cost you the same.'), findsOneWidget);
    expect(find.text('Lower tax'), findsNothing);
  });

  testWidgets('sharing a tax result leaves the income out', (t) async {
    await setUpPhone(t);
    await openPage(t, 'Tax result');
    await tapText(t, 'Share');
    final text = share.log.single.text!;
    expect(text, contains(TaxComparison(sampleTax).verdict));
    expect(text, isNot(contains('18,')));
    expect(text.toLowerCase(), isNot(contains('income:')));
  });

  testWidgets('tax tips promise nothing at ₹5, 12 and 20 lakh', (t) async {
    await setUpPhone(t, height: 5000);
    await openPage(t, 'Smart Tax Optimiser');
    for (final (salary, words) in [
      ('500000', 'nothing to do'),
      ('1200000', 'nothing to do'),
      ('2000000', 'already your cheapest')
    ]) {
      await t.enterText(find.byType(TextField), salary);
      await t.pumpAndSettle();
      expect(find.textContaining(words), findsOneWidget, reason: salary);
      expect(find.text('Steps'), findsNothing);
    }
    await t.enterText(find.byType(TextField), '5400000');
    await t.pumpAndSettle();
    expect(find.text('Steps'), findsOneWidget);
  });

  testWidgets('tax tips agree with the result when the Old Regime is lower', (t) async {
    const best = TaxInput(salary: 1500000, hra: 300000, investments: 150000, healthFamily: 25000, healthParents: 50000,
        parentOver60: true, ownNps: 50000, homeLoan: 200000);
    await setUpPhone(t, height: 3000);
    await t.pumpWidget(frame(const TaxResultsScreen(input: best)));
    expect(find.text('The Old Regime costs you ₹48,100 less.'), findsOneWidget);
    await tapText(t, 'Open');
    expect(find.textContaining('The Old Regime is already your cheapest'), findsOneWidget);
    expect(find.textContaining('New Regime is already'), findsNothing);
  });

  testWidgets('HRA: empty boxes are asked for, and the answer follows the city', (t) async {
    await setUpPhone(t, height: 3000);
    await openPage(t, 'HRA Exemption');
    expect(find.textContaining('Bengaluru, Hyderabad, Pune and Ahmedabad'), findsOneWidget);
    await tapText(t, 'Calculate HRA');
    expect(find.text('Enter your basic pay.'), findsOneWidget);
    expect(find.text('HRA exempt, a year'), findsNothing);
    await tapText(t, 'For a year');
    await t.enterText(amountBox('Basic + dearness allowance, a year'), '600000');
    await t.enterText(amountBox('HRA you get, a year'), '300000');
    await t.enterText(amountBox('Rent you pay, a year'), '400000');
    await t.pumpAndSettle();
    expect(find.text('₹3,00,000'), findsWidgets);
    await tapText(t, 'Other cities (40%)');
    expect(find.text('₹2,40,000'), findsWidgets);
    expect(find.text('₹60,000'), findsWidgets);
  });

  testWidgets('GST screen offers the current rates, 3% for gold, and paise', (t) async {
    await setUpPhone(t, height: 3000);
    await openPage(t, 'GST Calculator');
    for (final rate in ['3%', '5%', '18%', '40%', 'Other']) {
      expect(find.text(rate), findsOneWidget);
    }
    expect(find.text('12%'), findsNothing);
    expect(find.text('28%'), findsNothing);
    await tapText(t, 'GST is included');
    await t.enterText(find.byType(TextField), '99');
    await t.pumpAndSettle();
    expect(find.text('₹83.90'), findsWidgets);
    expect(find.text('₹7.55'), findsNWidgets(2));
    expect(find.text('₹99.00'), findsOneWidget);
    await tapText(t, 'Add GST');
    await tapText(t, '5%');
    await t.enterText(find.byType(TextField), '101');
    await t.pumpAndSettle();
    expect(find.text('₹2.53'), findsNWidgets(2));
    expect(find.text('₹106.06'), findsWidgets);
    await t.enterText(find.byType(TextField), '9' * 300);
    await t.pumpAndSettle();
    expect(find.textContaining('largest amount'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('Salary', () {
    Future<void> open(WidgetTester t, String ctc) async {
      await setUpPhone(t, height: 4000);
      await openPage(t, 'Salary Calculator');
      await t.enterText(amountBox('Annual CTC'), ctc);
      await tapText(t, 'Calculate Take-Home');
    }

    testWidgets('professional tax can be turned off, and PF can stop at the limit', (t) async {
      await open(t, '1200000');
      // 12,00,000 less 57,600 employer PF, 57,600 employee PF and 2,500; no income tax
      expect(find.textContaining('₹10,82,300 a year'), findsOneWidget);
      await tapText(t, 'My state charges professional tax');
      expect(find.textContaining('₹10,84,800 a year'), findsOneWidget);
      await t.enterText(amountBox('Annual CTC'), '1500000');
      await t.pumpAndSettle();
      expect(find.text('₹1,05,811'), findsWidgets);
      await tapText(t, '₹25,000 a month at most');
      await tapText(t, 'My state charges professional tax');
      expect(find.text('₹1,11,135'), findsWidgets);
    });
    testWidgets('the city changes the HRA at once', (t) async {
      await open(t, '1500000');
      expect(find.text('₹3,00,000'), findsOneWidget);
      await tapText(t, 'Other city');
      expect(find.text('₹3,00,000'), findsNothing);
      expect(find.text('₹2,40,000'), findsOneWidget);
    });
    testWidgets('an empty box asks for the pay and shows no old answer', (t) async {
      await open(t, '1500000');
      await t.enterText(amountBox('Annual CTC'), '');
      await tapText(t, 'Calculate Take-Home');
      expect(find.text('Monthly take-home'), findsNothing);
      expect(find.textContaining('Enter your'), findsOneWidget);
    });
    testWidgets('never below zero', (t) async {
      await open(t, '2000');
      expect(find.textContaining('-₹'), findsNothing);
      expect(find.text('Monthly take-home'), findsOneWidget);
    });
  });

  testWidgets('Gratuity: the limit, part years and short service', (t) async {
    await setUpPhone(t, height: 3000);
    await openPage(t, 'Gratuity Calculator');
    await typeValue(t, 'Length of service', '10.6');
    // 10.6 years is 127 months and a bit: not a whole number of months.
    expect(find.text('Type part of a year in the months box.'), findsOneWidget);
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, '10');
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).last, '7');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('11'), findsOneWidget);
    await tapText(t, 'Not covered');
    expect(find.text('10'), findsOneWidget);
    await tapText(t, 'Covered by the law');
    await typeValue(t, 'Monthly basic + DA', '500000');
    expect(find.textContaining('only has to pay ₹20,00,000'), findsOneWidget);
    await typeValue(t, 'Length of service', '1');
    expect(find.textContaining('fixed-term contract, who qualify after 1 year'), findsOneWidget);
  });

  testWidgets('EPF: 8.25% stays 8.25%, and there is a box for today’s balance', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'EPF Calculator');
    expect(find.text('₹75,58,597'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp('^Edit Interest rate')));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('8.25%'), findsOneWidget);
    expect(find.text('₹75,58,597'), findsOneWidget);
    expect(find.text('₹1,517'), findsOneWidget, reason: 'with ₹2,083 it makes ₹3,600');
    expect(find.text('₹2,083'), findsOneWidget);
    await typeValue(t, 'EPF balance today', '500000');
    expect(find.text('₹1,29,51,308'), findsOneWidget);
    expect(find.textContaining('₹25,000 a month goes'), findsOneWidget);
    await typeValue(t, 'Monthly basic + DA', '200000');
    expect(find.textContaining('part above ₹2,50,000 is taxed'), findsOneWidget);
  });

  testWidgets('NPS: 20% for most people, 40% for government staff, and ages that fit', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'NPS Calculator');
    await typeValue(t, 'Part used to buy a pension', '20');
    expect(find.text('Cash, taxed'), findsOneWidget);
    expect(find.text('At least 20% has to buy a pension.'), findsOneWidget);
    await tapText(t, 'Government');
    expect(find.text('Cash, taxed'), findsNothing);
    expect(find.text('40%'), findsOneWidget);
    await typeValue(t, 'Retirement age', '35');
    await typeValue(t, 'Current age', '34');
    expect(find.text('35 years'), findsOneWidget);
    await typeValue(t, 'Current age', '35');
    expect(find.text('36 years'), findsOneWidget);
  });

  testWidgets('typed paise are rounded off, not read as a hundred times more', (t) async {
    await setUpPhone(t, height: 3000);
    await openPage(t, 'Salary Calculator');
    final box = find.byType(TextField).first;
    await t.tap(box);
    for (int i = 1; i <= '833333.33'.length; i++) {
      await t.enterText(box, t.widget<TextField>(box).controller!.text + '833333.33'[i - 1]);
    }
    expect(find.text('8,33,333.33'), findsOneWidget);
    await tapText(t, 'Calculate Take-Home');
    await t.pumpAndSettle();
    expect(find.text('8,33,333'), findsOneWidget);
    expect(find.text('₹8,33,333'), findsOneWidget, reason: 'the total CTC in the table');
  });

  testWidgets('EPF: 58 can be chosen at 54, and every age up to 59 works', (t) async {
    await setUpPhone(t, height: 3000);
    await openPage(t, 'EPF Calculator');
    await typeValue(t, 'Current age', '54');
    await typeValue(t, 'Retirement age', '58');
    expect(find.text('EPF balance at 58'), findsOneWidget);
    await typeValue(t, 'Current age', '59');
    expect(find.text('EPF balance at 60'), findsOneWidget);
    expect(find.text('Retirement age'), findsNothing);
  });

  testWidgets('NPS: leaving early leaves 20% in cash', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'NPS Calculator');
    await typeValue(t, 'Part used to buy a pension', '20');
    await typeValue(t, 'Retirement age', '40');
    // 5,000 a month at 10% for 10 years is 10,32,760. A fifth of it is cash.
    expect(find.text('₹10,32,760'), findsOneWidget);
    expect(find.text('₹2,06,552'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Cash, taxed'), findsNothing);
    await tapText(t, 'My employer retires me then, or I’ll have 15 years in NPS');
    expect(find.text('₹6,19,656'), findsOneWidget);
    await typeValue(t, 'Retirement age', '60');
    expect(find.textContaining('My employer retires me'), findsNothing);
  });

  testWidgets('ELSS: tax saved a year, the slab, and tax on selling', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'ELSS Calculator');
    expect(find.text('₹18,720'), findsOneWidget);
    expect(find.text('₹1,87,200'), findsOneWidget);
    expect(find.text('₹56,770'), findsOneWidget);
    expect(find.text('₹8,68,509'), findsOneWidget);
    await typeValue(t, 'Monthly SIP amount', '12500');
    expect(find.text('₹46,800'), findsOneWidget);
    await tapText(t, '5%');
    expect(find.text('₹7,800'), findsOneWidget);
  });

  testWidgets('deposits say how interest is taxed; PPF and Sukanya name the Old Regime', (t) async {
    for (final name in ['FD Calculator', 'RD Calculator', 'FD vs SIP']) {
      await setUpPhone(t, height: 4000);
      await openPage(t, name);
      expect(find.textContaining('slab rate'), findsWidgets, reason: name);
    }
    for (final name in ['PPF Calculator', 'SSY Calculator', 'ELSS Calculator']) {
      await setUpPhone(t, height: 5000);
      await openPage(t, name);
      expect(find.textContaining('only in the Old Regime'), findsWidgets, reason: name);
    }
    await setUpPhone(t, height: 4000);
    await openPage(t, 'SWP Calculator');
    expect(find.textContaining('profit is taxed'), findsOneWidget);
  });
}
