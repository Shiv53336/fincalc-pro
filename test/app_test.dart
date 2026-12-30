import 'dart:io';
import 'package:fincalc_pro/constants/app_info.dart';
import 'package:fincalc_pro/main.dart';
import 'package:fincalc_pro/screens/privacy_screen.dart';
import 'package:fincalc_pro/screens/tools.dart';
import 'package:fincalc_pro/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  Future<void> start(WidgetTester t) async {
    await t.pumpWidget(const FinCalcProApp());
    await t.pumpAndSettle();
  }

  group('The four tabs', () {
    testWidgets('keep what was typed', (t) async {
      await setUpPhone(t);
      await start(t);
      await tapText(t, 'Tax');
      await t.enterText(amountBox('Annual salary, before tax'), '1200000');
      await tapText(t, 'Loans');
      await tapText(t, 'Personal');
      await tapText(t, 'Tax');
      expect(t.widget<TextField>(amountBox('Annual salary, before tax')).controller!.text, '12,00,000');
      await tapText(t, 'Loans');
      expect(find.text('₹16,607'), findsOneWidget, reason: '5 lakh at 12% for 3 years');
    });

    testWidgets('back goes to Home first and closes the app only from there', (t) async {
      await setUpPhone(t);
      int closed = 0;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.pop') closed++;
        return null;
      });
      await start(t);
      for (final tab in ['Tax', 'Invest', 'Loans']) {
        await tapText(t, tab);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.text('Quick Calculate'), findsOneWidget, reason: tab);
        expect(closed, 0);
      }
      await t.binding.handlePopRoute();
      expect(closed, 1);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
  });

  testWidgets('the first screen doesn’t wait for ads or Google Play', (t) async {
    // No answer from either service: Home is there after one frame.
    await setUpPhone(t);
    store.up = false;
    await t.pumpWidget(const FinCalcProApp());
    expect(find.text('Quick Calculate'), findsOneWidget);
  });

  group('Welcome', () {
    testWidgets('Skip works, and a name is a choice', (t) async {
      await setUpPhone(t, stored: {'onboarding_complete': false, 'user_name': ''});
      await start(t);
      expect(find.textContaining('$toolCount tools'), findsOneWidget);
      await tapText(t, 'Skip');
      expect(find.text('What should we call you?'), findsOneWidget);
      await tapText(t, 'Get started');
      expect(find.text('Quick Calculate'), findsOneWidget);
      expect(AppSettings.onboardingComplete, isTrue);
      expect(find.textContaining(RegExp(r'^Good (morning|afternoon|evening)$')), findsOneWidget);
    });

    testWidgets('the name box stays in view above the keyboard', (t) async {
      await setUpPhone(t, height: 640, stored: {'onboarding_complete': false});
      await start(t);
      await tapText(t, 'Skip');
      await t.tap(find.byType(TextField));
      t.view.viewInsets = const FakeViewPadding(bottom: 290);
      await t.pumpAndSettle();
      final box = t.getRect(find.byType(TextField)), button = t.getRect(find.byType(ElevatedButton));
      expect(box.top, greaterThan(0));
      expect(box.bottom, lessThan(button.top));
      expect(button.bottom, lessThanOrEqualTo(350));
    });
  });

  group('Home', () {
    testWidgets('a long name is shortened, and the button stays', (t) async {
      await setUpPhone(t, stored: {'user_name': 'Lakshmi Venkatasubramanian Iyer'});
      await openPage(t, 'Home');
      final r = t.getRect(find.byTooltip('Settings'));
      expect(r.right, lessThanOrEqualTo(360));
      expect(t.takeException(), isNull);
    });

    testWidgets('on a tablet the main cards share one row and stay low', (t) async {
      await setUpPhone(t, width: 1000, height: 1400);
      await openPage(t, 'Home');
      final a = t.getRect(find.text('SIP Calculator')), b = t.getRect(find.text('HRA Exemption'));
      expect(a.top, b.top);
      final card = t.getRect(find.ancestor(of: find.text('SIP Calculator'), matching: find.byType(InkWell)).first);
      expect(card.height, lessThan(160));
    });

    test('every tool has its own icon, and none is a dollar sign', () {
      expect(toolCount, 25);
      final icons = allTools.map((x) => x.icon).toList();
      expect(icons.toSet().length, icons.length);
      for (final money in [Icons.attach_money_rounded, Icons.price_check_rounded, Icons.monetization_on_rounded, Icons.paid_rounded]) {
        expect(icons, isNot(contains(money)));
      }
    });
  });

  testWidgets('the clock at the top of the phone can be read on Home', (t) async {
    Brightness? clock() => SystemChrome.latestStyle?.statusBarIconBrightness;
    for (final dark in [false, true]) {
      await setUpPhone(t, dark: dark);
      await openPage(t, 'Home');
      expect(clock(), Brightness.light, reason: 'on the blue header');
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
      await t.pumpAndSettle();
      expect(clock(), dark ? Brightness.light : Brightness.dark, reason: 'on the page');
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('no page shows a dollar sign, and Premium uses the icons of Home', (t) async {
    final dollars = {
      for (final i in [
        Icons.attach_money, Icons.price_check, Icons.monetization_on, Icons.paid, Icons.request_quote, //
        Icons.price_change, Icons.currency_exchange, Icons.local_atm, Icons.money, Icons.payments,
        Icons.attach_money_rounded, Icons.price_check_rounded, Icons.monetization_on_rounded, Icons.paid_rounded, //
        Icons.request_quote_rounded, Icons.price_change_rounded, Icons.currency_exchange_rounded,
        Icons.local_atm_rounded, Icons.money_rounded, Icons.payments_rounded,
      ])
        i.codePoint
    };
    for (final premium in [false, true]) {
      await setUpPhone(t, height: 6000, premium: premium);
      for (final name in pages.keys) {
        await openPage(t, name);
        final shown = [for (final i in t.widgetList<Icon>(find.byType(Icon))) i.icon?.codePoint];
        expect(shown.where(dollars.contains), isEmpty, reason: name);
        expect(find.textContaining(r'$'), findsNothing, reason: name);
      }
    }
    await openPage(t, 'Premium');
    for (final tool in allTools.where((x) => x.pro)) {
      expect(find.byIcon(tool.icon), findsOneWidget, reason: tool.name);
    }
  });

  testWidgets('with larger text an empty box shows no example that looks typed', (t) async {
    for (final double text in [1.3, 2]) {
      await setUpPhone(t, height: 4000, text: text);
      await openPage(t, 'HRA Exemption');
      await t.enterText(find.byType(TextField).first, '50000');
      await tapText(t, 'Calculate HRA');
      expect(find.textContaining('Enter the rent'), findsOneWidget);
      expect(find.text('25,000'), findsNothing);
      expect(find.text('30,000'), findsNothing);
      for (final name in ['Income Tax', 'Salary Calculator', 'GST Calculator', 'Smart Tax Optimiser']) {
        await openPage(t, name);
        for (final box in t.widgetList<TextField>(find.byType(TextField))) {
          expect(box.decoration!.hintText, isNull, reason: name);
        }
      }
    }
  });

  testWidgets('Settings: name, dark mode, restore, privacy policy and version', (t) async {
    await setUpPhone(t, height: 1400);
    await start(t);
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Ravi');
    await tapText(t, 'Save name');
    await tapText(t, 'Dark');
    expect(Theme.of(t.element(find.text('Dark'))).brightness, Brightness.dark);
    expect(find.text('Restore an earlier purchase'), findsOneWidget);
    expect(find.textContaining('Version 1.1.0'), findsOneWidget);
    await tapText(t, 'Privacy policy');
    expect(find.text('Ads (Google AdMob)'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.textContaining(', Ravi'), findsOneWidget);
    await AppSettings.init();
    expect(AppSettings.themeMode.value, ThemeMode.dark, reason: 'kept for next time');
  });

  testWidgets('dark mode follows the phone', (t) async {
    await setUpPhone(t, dark: true);
    await start(t);
    expect(Theme.of(t.element(find.text('Quick Calculate'))).brightness, Brightness.dark);
  });

  group('With a screen reader', () {
    testWidgets('a slider says its name and its value', (t) async {
      final handle = t.ensureSemantics();
      await setUpPhone(t);
      await openPage(t, 'EMI Calculator');
      final node = t.getSemantics(find.byType(Slider).first).getSemanticsData();
      expect(node.label, 'Loan amount');
      expect(node.value, '₹50,00,000');
      expect(node.increasedValue, startsWith('₹'));
      handle.dispose();
    });

    testWidgets('tabs and choices say which one is chosen', (t) async {
      final handle = t.ensureSemantics();
      await setUpPhone(t);
      await start(t);
      await tapText(t, 'Loans');
      bool? chosen(String label) => t.getSemantics(find.bySemanticsLabel(RegExp('^$label')).last).flagsCollection.isSelected.toBoolOrNull();
      expect(chosen('Loans'), isTrue);
      expect(chosen('Tax'), isFalse);
      expect(chosen('Car'), isFalse);
      await tapText(t, 'Car');
      expect(chosen('Car'), isTrue);
      expect(t.getSemantics(find.bySemanticsLabel('Car')).flagsCollection.isButton, isTrue);
      handle.dispose();
    });
  });

  test('the privacy page in the app and the one on the web say the same', () {
    String plain(String html) => html
        .replaceAll(RegExp(r'<(style|title)[\s\S]*?</\1>'), '')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ');
    final web = plain(File('privacy_policy.html').readAsStringSync());
    final whole = File('privacy_policy.html').readAsStringSync();
    expect(whole, contains('<title>${AppInfo.name} - Privacy Policy</title>'));
    expect(web, contains('${AppInfo.name} | Last changed on $privacyUpdated'));
    for (final (title, lines) in privacyPolicy) {
      expect(web, contains(title));
      for (final l in lines) {
        expect(web, contains(l));
      }
    }
  });

  test('the store text is about this app and this year', () {
    final text = File('PLAY_STORE_LISTING.md').readAsStringSync();
    expect(text, contains('FY 2026-27'));
    expect(text, contains(AppInfo.name));
    expect(text, contains('Countries: India only'));
    expect(text, contains('$toolCount tools'));
    for (final old in ['2025-26', '100% accurate', 'Rs.', '[your-username]', '13 ']) {
      expect(text, isNot(contains(old)), reason: old);
    }
  });
}
