import 'package:fincalc_pro/services/goal_storage.dart';
import 'package:fincalc_pro/services/scenario_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  Future<void> open(WidgetTester t, String name, {bool premium = false}) async {
    await setUpPhone(t, height: 5000, premium: premium);
    await openPage(t, name);
  }

  List<String> texts(WidgetTester t) =>
      t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? '').where((x) => x.isNotEmpty).toList();

  testWidgets('a typed number is used exactly, and one outside the limits gets a reason', (t) async {
    await open(t, 'EMI Calculator');
    await typeValue(t, 'Interest rate', '8.35');
    expect(find.text('₹42,918'), findsOneWidget);
    expect(find.text('₹53,00,236'), findsOneWidget);
    await tapText(t, 'Personal');
    await typeValue(t, 'Loan amount', '125000');
    expect(find.text('₹4,152'), findsOneWidget);
    await typeValue(t, 'Loan amount', '50000');
    expect(find.text('₹1,661'), findsOneWidget);
    await typeValue(t, 'Interest rate', '75');
    expect(find.text('Enter a number from 0% to 60%.'), findsOneWidget);
    await tapText(t, 'Cancel');
    expect(find.text('12%'), findsOneWidget);
  });

  testWidgets('the box for typing shows the range and has the old number selected', (t) async {
    await open(t, 'EMI Calculator');
    await t.tap(find.bySemanticsLabel(RegExp('^Edit Loan amount')));
    await t.pumpAndSettle();
    expect(find.text('From ₹1 to ₹10,00,00,00,000'), findsOneWidget);
    final c = t.widget<TextField>(find.byType(TextField)).controller!;
    expect(c.text, '50,00,000');
    expect(c.selection, const TextSelection(baseOffset: 0, extentOffset: 9));
  });

  testWidgets('loans and deposits take months', (t) async {
    await open(t, 'FD Calculator');
    await typeValue(t, 'Time period', '1.5');
    expect(find.text('1 year 6 months'), findsOneWidget);
    expect(find.text('₹5,54,851'), findsOneWidget);
    await typeValue(t, 'Time period', '1');
    expect(find.text('1 year 6 months'), findsOneWidget, reason: 'the months box still says 6');
    await open(t, 'EMI Calculator');
    await tapText(t, 'Personal');
    await typeValue(t, 'Time period', '2.5');
    expect(find.text('₹19,374'), findsOneWidget);
    expect(find.text('2 years 6 months'), findsOneWidget);
  });

  testWidgets('sliders land on round amounts', (t) async {
    for (final (page, label) in [
      ('SIP Calculator', 'Monthly SIP amount'),
      ('SWP Calculator', 'Savings at the start'),
      ('Inflation Calculator', 'Cost today'),
      ('EMI Calculator', 'Loan amount'),
    ]) {
      await open(t, page);
      final slider = find.descendant(
          of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first, matching: find.byType(Slider));
      for (final dx in [30.0, 63.0, 101.0, -77.0]) {
        await t.drag(slider, Offset(dx, 0));
        await t.pumpAndSettle();
        final s = t.widget<Slider>(slider).value;
        final digits = s.toStringAsFixed(0).replaceFirst(RegExp(r'0+$'), '');
        expect(digits.length, lessThanOrEqualTo(3), reason: '$page stopped at $s');
        expect(s % 500, 0, reason: '$page stopped at $s');
      }
    }
  });

  testWidgets('the rate shown is the rate used', (t) async {
    await open(t, 'SIP Calculator');
    await t.drag(find.byType(Slider).at(1), const Offset(47, 0));
    await t.pumpAndSettle();
    final double rate = t.widget<Slider>(find.byType(Slider).at(1)).value;
    expect((rate * 10).round() / 10, closeTo(rate, 1e-9));
    await typeValue(t, 'Expected return', '19.1');
    expect(find.text('₹18,03,845'), findsWidgets);
  });

  testWidgets('SIP: columns have names, and one year is “1 year”', (t) async {
    await open(t, 'SIP Calculator');
    expect(texts(t), containsAllInOrder(['Growth over time', 'After', 'Invested', 'Value', '1 year']));
    for (final page in pages.keys) {
      await open(t, page);
      expect(find.textContaining(RegExp(r'\b1 years')), findsNothing, reason: page);
      expect(find.textContaining('Rs.'), findsNothing, reason: page);
    }
  });

  testWidgets('FD shows the interest once', (t) async {
    await open(t, 'FD Calculator');
    expect(find.text('₹2,07,389'), findsOneWidget);
  });

  testWidgets('RD: the Post Office amount, and the table ends on it', (t) async {
    await open(t, 'RD Calculator');
    await typeValue(t, 'Interest rate', '6.7');
    await typeValue(t, 'Monthly deposit', '500');
    await typeValue(t, 'Time period', '5');
    expect(find.text('₹35,683'), findsNWidgets(2));
  });

  testWidgets('FD vs SIP: the right winner, and like with like', (t) async {
    await open(t, 'FD vs SIP');
    expect(find.text('SIP gives more, by'), findsOneWidget);
    expect(find.text('₹5,86,373'), findsOneWidget);
    expect(find.text('FD'), findsNothing, reason: 'a monthly deposit is an RD');
    await tapText(t, 'One time: FD or mutual fund');
    expect(find.text('₹31,058'), findsWidgets);
    expect(find.text('₹20,016'), findsWidgets);
    expect(find.text('RD'), findsNothing);
  });

  testWidgets('PPF runs in blocks of 5 years', (t) async {
    await open(t, 'PPF Calculator');
    await typeValue(t, 'Time period', '17');
    expect(find.textContaining('then in blocks of 5'), findsOneWidget);
    await tapText(t, 'Cancel');
    expect(find.text('15 years'), findsOneWidget);
    await typeValue(t, 'Yearly deposit', '1025');
    expect(find.text('PPF takes multiples of ₹50.'), findsOneWidget);
  });

  testWidgets('Sukanya: 21 years from opening, from ₹250, and age 9 at most', (t) async {
    await open(t, 'SSY Calculator');
    await typeValue(t, 'Yearly deposit', '150000');
    await typeValue(t, 'Her age when you open it', '5');
    expect(find.text('₹71,82,119'), findsWidgets);
    expect(find.textContaining('when she is 26'), findsOneWidget);
    await typeValue(t, 'Her age when you open it', '10');
    expect(find.textContaining('Enter a number from'), findsOneWidget);
    await tapText(t, 'Cancel');
    await typeValue(t, 'Yearly deposit', '250');
    expect(find.text('₹250'), findsWidgets);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('SWP: when the money runs out, and what the last year holds', (t) async {
    await open(t, 'SWP Calculator');
    await typeValue(t, 'Savings at the start', '1000000');
    await typeValue(t, 'Monthly withdrawal', '50000');
    expect(find.text('1 year 10 months'), findsOneWidget);
    expect(find.text('₹4,76,871'), findsOneWidget);
    expect(find.text('₹10,76,871'), findsOneWidget);
  });

  testWidgets('Prepayment: small amounts, a shorter loan, and the last payment', (t) async {
    await open(t, 'Loan Prepayment', premium: true);
    expect(texts(t), contains('From here, each row is a whole year added up'));
    expect(find.text('Loan Prepayment'), findsOneWidget);
    await tapText(t, 'Every month');
    expect(find.text('₹11,73,056'), findsOneWidget);
    await tapText(t, 'One time');
    await typeValue(t, 'Time period', '2');
    expect(find.text('₹17,106'), findsOneWidget);
    await typeValue(t, 'Loan amount', '4400000');
    await typeValue(t, 'Interest rate', '12.9');
    await typeValue(t, 'Time period', '1');
    await typeValue(t, 'Extra payment', '4410000');
    expect(find.text('1 year'), findsNWidgets(2), reason: 'the period and the new period');
  });

  testWidgets('Affordability: nothing below zero, and a shortfall is said', (t) async {
    await open(t, 'EMI Affordability');
    await typeValue(t, 'EMIs you pay now', '60000');
    expect(find.textContaining('already take more than 40%'), findsOneWidget);
    expect(find.textContaining('-₹'), findsNothing);
    await typeValue(t, 'Monthly take-home pay', '50000');
    await typeValue(t, 'EMIs you pay now', '10000');
    await typeValue(t, 'Monthly expenses', '80000');
    expect(find.textContaining('₹40,000 short every month'), findsOneWidget);
    expect(find.textContaining('debt-to-income'), findsOneWidget);
  });

  testWidgets('Inflation: whole years only, and it says so', (t) async {
    await open(t, 'Inflation Calculator');
    await typeValue(t, 'Time period', '2.9');
    expect(find.text('Enter a whole number.'), findsOneWidget);
    await t.enterText(find.byType(TextField), '2');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('₹1,12,360'), findsWidgets);
    expect(find.text('Cost after 2 years'), findsOneWidget);
  });

  testWidgets('Cost of delay names the money that was never paid in', (t) async {
    await open(t, 'Cost of Delay');
    expect(find.text('₹14,76,135'), findsOneWidget);
    expect(find.textContaining('₹1,80,000 of that is money you didn’t pay in'), findsOneWidget);
    await typeValue(t, 'Time period, from today', '5');
    expect(t.takeException(), isNull);
  });

  group('Goal planner', () {
    testWidgets('the sums, and House keeps its amount', (t) async {
      await open(t, 'Goal Planner', premium: true);
      expect(find.text('₹38,540'), findsOneWidget);
      expect(find.text('₹28,83,025'), findsOneWidget);
      expect(find.text('₹89,54,238'), findsNWidgets(2), reason: 'the target, and the last row of the table');
      await tapText(t, 'House');
      expect(find.text('₹50,00,000'), findsOneWidget);
    });
    testWidgets('a saved goal is there next time', (t) async {
      await open(t, 'Goal Planner');
      await typeValue(t, 'Time period', '7');
      await tapText(t, 'Save this goal');
      expect(find.text('Goal saved. It’s in the list below.'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await openPage(t, 'Goal Planner');
      expect(find.text('10 years'), findsOneWidget);
      await tapText(t, 'House, ₹50,00,000');
      expect(find.text('7 years'), findsOneWidget);
      // The same goal again would only be a copy.
      await tapText(t, 'Save this goal');
      expect(find.textContaining('saved already'), findsOneWidget);
      await typeValue(t, 'Time period', '8');
      // The second one needs Premium, and the offer can be bought from.
      await tapText(t, 'Save this goal');
      await t.tap(find.textContaining('Unlock Premium for').last);
      await t.pumpAndSettle();
      expect(store.buys, 1);
      await t.tap(find.byTooltip('Delete this goal'));
      await t.pumpAndSettle();
      expect(find.text('House, ₹50,00,000'), findsNothing);
    });
  });

  testWidgets('with large text the payment table puts its figures under each other', (t) async {
    await setUpPhone(t, height: 9000, premium: true);
    await openPage(t, 'Loan Prepayment');
    expect(find.text('Month 1'), findsNothing);
    await setUpPhone(t, height: 9000, premium: true, text: 2);
    await openPage(t, 'Loan Prepayment');
    expect(find.text('Month 1'), findsOneWidget);
    expect(find.text('Year 2'), findsOneWidget);
    // As large as the letters around it: 13 points, twice.
    expect(t.getRect(find.text('₹29,95,215')).height, greaterThan(26));
  });

  testWidgets('a 1-year loan says when an extra payment counts, and why it saves nothing', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'Loan Prepayment');
    await typeValue(t, 'Time period', '2');
    expect(find.text('Paid at the end of year 1.'), findsOneWidget);
    await typeValue(t, 'Time period', '1');
    expect(find.textContaining('this loan’s last EMI'), findsOneWidget);
    await tapText(t, 'Every year');
    expect(find.textContaining('this loan’s last EMI'), findsOneWidget);
    await tapText(t, 'Every month');
    expect(find.textContaining('this loan’s last EMI'), findsNothing);
    expect(find.textContaining('sooner'), findsOneWidget);
  });

  testWidgets('two saved results line up, and hold every figure that was typed', (t) async {
    Future<void> save() async {
      await t.tap(find.byTooltip('Save this calculation'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
    }

    // Each page is saved twice, with another age, period or rate.
    for (final (page, change) in <(String, Future<void> Function())>[
      ('EPF Calculator', () => typeValue(t, 'Retirement age', '60')),
      ('NPS Calculator', () => typeValue(t, 'Retirement age', '65')),
      ('Inflation Calculator', () => typeValue(t, 'Time period', '20')),
      ('SWP Calculator', () => typeValue(t, 'Monthly withdrawal', '90000')),
      ('FD vs SIP', () => tapText(t, 'One time: FD or mutual fund')),
      ('Cost of Delay', () => typeValue(t, 'Expected return (a year)', '9')),
      ('ELSS Calculator', () => typeValue(t, 'Expected return (a year)', '9')),
      ('EMI Affordability', () => typeValue(t, 'Interest rate (a year)', '10')),
      ('Loan Prepayment', () => tapText(t, 'Every month')),
      ('Gratuity Calculator', () => tapText(t, 'Not covered')),
    ]) {
      await setUpPhone(t, height: 4000, premium: true);
      await openPage(t, page);
      await save();
      await change();
      await save();
      final both = await ScenarioStorage.loadAll();
      expect(both, hasLength(2), reason: page);
      expect(both[0].results.keys, both[1].results.keys, reason: page);
      expect(both[0].results, isNot(both[1].results), reason: page);
    }
  });

  testWidgets('one damaged entry leaves the others alone', (t) async {
    const goal = '{"id":"1","type":"Car","cost":900000,"years":5,"rate":12,"inflation":6}';
    const calc = '{"id":"1","name":"Mine","calculator":"SIP Calculator","savedAt":"2026-01-01T00:00:00.000","results":{"A":"1"}}';
    await setUpPhone(t, height: 4000, premium: true, stored: {
      'saved_goals': '[{"id":"2","type":"Car"},$goal,7]',
      'saved_scenarios': '[null,$calc,{"id":"2"}]',
    });
    expect((await GoalStorage.loadAll()).single.cost, 900000);
    expect((await ScenarioStorage.loadAll()).single.name, 'Mine');
    await openPage(t, 'Goal Planner');
    await t.ensureVisible(find.text('Save this goal'));
    await t.pumpAndSettle();
    // Two quick taps save it once.
    await t.tap(find.text('Save this goal'));
    await t.tap(find.text('Save this goal'));
    await t.pumpAndSettle();
    expect(await GoalStorage.loadAll(), hasLength(2));
  });

  testWidgets('any calculation can be saved, found again and compared', (t) async {
    await open(t, 'EMI Calculator', premium: true);
    await t.tap(find.byTooltip('Save this calculation'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await tapText(t, 'Car');
    await t.tap(find.byTooltip('Save this calculation'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'New car');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await openPage(t, 'Save & Compare');
    await tapText(t, 'New car');
    await tapText(t, 'EMI Calculator');
    expect(find.text('₹43,391'), findsOneWidget);
    expect(find.text('Monthly EMI'), findsOneWidget);
    await t.tap(find.byTooltip('Delete New car'));
    await t.pumpAndSettle();
    expect(find.text('New car'), findsNothing);
  });

  testWidgets('every calculator has a save button, once there is a result', (t) async {
    const none = {'Welcome', 'Home', 'Smart Tax Optimiser', 'Income Tax', 'HRA Exemption', 'Salary Calculator', //
      'Goal Planner', 'Financial Health Score', 'Save & Compare', 'Tax tips from the result', 'Premium', 'Settings', 'Privacy'};
    for (final page in pages.keys) {
      await open(t, page);
      expect(find.byTooltip('Save this calculation'), none.contains(page) ? findsNothing : findsOneWidget, reason: page);
    }
  });

  testWidgets('Health score starts empty and never sells on made-up figures', (t) async {
    await open(t, 'Financial Health Score');
    expect(find.text('out of 100'), findsNothing);
    expect(find.textContaining('Share my score'), findsNothing);
    await t.pump(const Duration(seconds: 20));
    expect(find.byType(BottomSheet), findsNothing);
    await typeValue(t, 'Monthly income', '60000');
    await typeValue(t, 'Monthly expenses', '200000');
    await typeValue(t, 'Monthly investments', '50000');
    expect(find.text('out of 100'), findsOneWidget);
    expect(find.textContaining('add up to more than your income'), findsOneWidget);
  });
}
