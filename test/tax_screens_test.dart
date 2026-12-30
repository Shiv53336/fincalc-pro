import 'package:fincalc_pro/screens/gst_calculator.dart';
import 'package:fincalc_pro/screens/hra_calculator.dart';
import 'package:fincalc_pro/screens/income_tax_screen.dart';
import 'package:fincalc_pro/screens/salary_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Income tax screen shows FY 2026-27 only', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IncomeTaxInputScreen()));
    expect(find.text('FY 2026-27'), findsOneWidget);
    expect(find.textContaining('2025-26'), findsNothing);

    await tester.tap(find.text('Old Regime'));
    await tester.pumpAndSettle();
    expect(find.text('Investments (s.123, was 80C)'), findsOneWidget);
  });

  testWidgets('HRA screen names the cities with the 50% limit', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HraCalculatorScreen()));
    expect(find.textContaining('Bengaluru, Hyderabad, Pune and Ahmedabad'), findsOneWidget);
  });

  testWidgets('GST screen offers the current rates', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GstCalculatorScreen()));
    for (final rate in ['5%', '18%', '40%']) {
      expect(find.text(rate), findsOneWidget);
    }
    expect(find.text('12%'), findsNothing);
    expect(find.text('28%'), findsNothing);
    expect(find.text('Rs.11,800'), findsWidgets); // Rs.10,000 at the 18% default
  });

  testWidgets('Salary calculator takes Rs.2,500 professional tax for the year', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SalaryCalculatorScreen()));
    await tester.enterText(find.byType(TextField), '1200000');
    await tester.tap(find.text('Calculate Take-Home →'));
    await tester.pumpAndSettle();
    // 12,00,000 less 57,600 employer PF, 57,600 employee PF and 2,500; no income tax
    expect(find.text('Annual: Rs.10,82,300'), findsOneWidget);
  });
}
