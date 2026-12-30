import 'dart:io';
import 'package:fincalc_pro/constants/app_info.dart';
import 'package:fincalc_pro/screens/premium_screen.dart';
import 'package:fincalc_pro/services/ad_service.dart';
import 'package:fincalc_pro/services/nudge_service.dart';
import 'package:fincalc_pro/services/premium_manager.dart';
import 'package:fincalc_pro/services/purchase_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:share_plus/share_plus.dart';
import 'support.dart';
import 'play.dart';

void main() {
  group('Buying Premium', () {
    Future<void> open(WidgetTester t) async {
      await setUpPhone(t, height: 2000);
      await t.pumpWidget(frame(const PremiumScreen()));
      await PurchaseService().sync();
      await t.pumpAndSettle();
    }

    testWidgets('shows the price Google Play charges', (t) async {
      await open(t);
      expect(find.text('Buy Premium for ₹149.00'), findsOneWidget);
    });

    testWidgets('says so at once when it worked, and takes the offers away', (t) async {
      await open(t);
      await tapText(t, 'Buy Premium for ₹149.00');
      expect(store.buys, 1);
      store.send(PurchaseStatus.purchased);
      await t.pumpAndSettle();
      expect(find.text('You’re Premium'), findsOneWidget);
      expect(find.text(PurchaseService.thanks), findsOneWidget);
      expect(find.textContaining('Buy Premium'), findsNothing);
      expect(store.finished, 1);
      expect(AdService.shouldShowAds, isFalse);
      await openPage(t, 'Home');
      expect(find.text('₹149.00'), findsNothing);
      expect(find.text('PRO'), findsWidgets);
    });

    testWidgets('names what happened when it did not work', (t) async {
      for (final (status, words) in [
        (PurchaseStatus.canceled, PurchaseService.cancelled),
        (PurchaseStatus.error, PurchaseService.failed),
        (PurchaseStatus.pending, PurchaseService.waiting),
      ]) {
        await open(t);
        store.send(status);
        await t.pumpAndSettle();
        expect(find.text(words), findsOneWidget);
        expect(PremiumManager.isPremium, isFalse);
      }
    });

    // Google's own package in place of the stand-in above, with only the phone's
    // Google Play service replaced, so that every event has its real shape.
    testWidgets('Google’s package: every end of a payment is named', (t) async {
      for (final (BillingResponse r, List<PurchaseWrapper> owned, String words, bool premium) in [
        (BillingResponse.userCanceled, [], PurchaseService.cancelled, false),
        (BillingResponse.error, [], PurchaseService.failed, false),
        (BillingResponse.networkError, [], PurchaseService.failed, false),
        (BillingResponse.itemAlreadyOwned, [bought()], PurchaseService.restored, true),
        (BillingResponse.itemAlreadyOwned, [bought(waiting: true)], PurchaseService.waiting, false),
      ]) {
        final play = await openPlay(t);
        await tapText(t, 'Buy Premium for ₹149.00');
        expect(play.launches, 1);
        play.owned = owned;
        play.answer(r);
        await t.pumpAndSettle();
        expect(find.text(words), findsOneWidget, reason: '$r');
        expect(PremiumManager.isPremium, premium);
        await t.pump(const Duration(seconds: 20));
      }
      final play = await openPlay(t);
      await tapText(t, 'Buy Premium for ₹149.00');
      play.answer(BillingResponse.ok, [bought()]);
      await t.pumpAndSettle();
      expect(find.text(PurchaseService.thanks), findsOneWidget);
      expect(play.acknowledged, 1);
    });

    testWidgets('Google’s package: buying again gives back what is owned', (t) async {
      final play = await openPlay(t);
      play
        ..launch = BillingResponse.itemAlreadyOwned
        ..owned = [bought()];
      await tapText(t, 'Buy Premium for ₹149.00');
      expect(find.text(PurchaseService.restored), findsOneWidget);
      expect(PremiumManager.isPremium, isTrue);
    });

    testWidgets('Google’s package: Buy and Restore work once Google Play is back', (t) async {
      final play = await openPlay(t, up: false);
      await tapText(t, 'Buy Premium for ₹99');
      expect(find.text(PurchaseService.unreachable), findsOneWidget);
      play.up = true;
      await tapText(t, 'Buy Premium for ₹99');
      expect(play.launches, 1);
      final later = await openPlay(t, up: false);
      later
        ..up = true
        ..owned = [bought()];
      await tapText(t, 'Restore an earlier purchase');
      expect(find.text(PurchaseService.restored), findsOneWidget);
    });

    testWidgets('Restore during the check at the start gives that answer', (t) async {
      await setUpPhone(t, height: 2000);
      await t.pumpWidget(frame(const PremiumScreen()));
      store.owned = true;
      await Future.wait([PurchaseService().sync(), PurchaseService().restorePurchases()]);
      await t.pumpAndSettle();
      expect(find.text(PurchaseService.restored), findsOneWidget);
      expect(PremiumManager.isPremium, isTrue);
    });

    testWidgets('asks Google Play again each time', (t) async {
      await open(t);
      store.up = false;
      await tapText(t, 'Buy Premium for ₹149.00');
      expect(find.text(PurchaseService.unreachable), findsOneWidget);
      expect(find.textContaining('test account'), findsNothing);
      expect(store.buys, 0);
      store.up = true;
      await tapText(t, 'Buy Premium for ₹149.00');
      expect(store.buys, 1);
    });

    testWidgets('without the product it says so and the button works again', (t) async {
      await open(t);
      store.hasProduct = false;
      await t.tap(find.textContaining('Buy Premium'));
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      expect(find.text(PurchaseService.unreachable), findsOneWidget);
      expect(t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNotNull);
    });

    testWidgets('restore always answers', (t) async {
      await open(t);
      await tapText(t, 'Restore an earlier purchase');
      expect(find.text(PurchaseService.nothingToRestore), findsOneWidget);
      store.owned = true;
      await tapText(t, 'Restore an earlier purchase');
      expect(find.text(PurchaseService.restored), findsOneWidget);
      expect(PremiumManager.isPremium, isTrue);
    });

    testWidgets('a refund takes Premium away when the app opens, but no answer changes nothing', (t) async {
      await setUpPhone(t, premium: true);
      await t.pumpWidget(frame(const PremiumScreen()));
      store.answersRestore = false;
      final silent = PurchaseService().sync();
      await t.pump(const Duration(seconds: 6));
      await silent;
      expect(PremiumManager.isPremium, isTrue);
      store
        ..answersRestore = true
        ..up = false;
      await PurchaseService().sync();
      expect(PremiumManager.isPremium, isTrue);
      store.up = true;
      await PurchaseService().sync();
      expect(PremiumManager.isPremium, isFalse);
    });
  });

  testWidgets('the locked table: a failed buy says so, and “Maybe later” only folds the offer', (t) async {
    await setUpPhone(t, height: 4000);
    await openPage(t, 'Loan Prepayment');
    await typeValue(t, 'Loan amount', '4000000');
    store.up = false;
    await t.tap(find.textContaining('Unlock Premium for'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Buy for'));
    await t.pumpAndSettle();
    expect(find.text(PurchaseService.unreachable), findsOneWidget);
    expect(t.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Unlock Premium for ₹99')).onPressed, isNotNull);
    await tapText(t, 'Maybe later');
    expect(find.text('Full payment table is part of Premium'), findsOneWidget);
    expect(find.text('₹40,00,000'), findsWidgets, reason: 'the page is still open, with what was typed');
    await PremiumManager.setPremium(true);
    await t.pumpAndSettle();
    expect(find.text('What you pay and still owe'), findsOneWidget);
  });

  group('Offers', () {
    testWidgets('both buttons are in view on small phones with large text', (t) async {
      for (final (double w, double h, double text) in [(360, 800, 1), (360, 640, 1), (320, 480, 2), (740, 360, 1.3)]) {
        await setUpPhone(t, width: w, height: h, text: text, stored: {'install_date': '2020-01-01T00:00:00.000'});
        await openPage(t, 'Home');
        for (final words in ['Unlock Premium for', 'Maybe later']) {
          final r = t.getRect(find.textContaining(words));
          expect(r.top >= 0 && r.bottom <= h, isTrue, reason: '$words on $w x $h');
        }
        expect(t.takeException(), isNull);
        await tapText(t, 'Maybe later');
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the loan offer doesn’t open over another tab', (t) async {
      await setUpPhone(t);
      await openPage(t, 'Home');
      await tapText(t, 'Loans');
      await typeValue(t, 'Loan amount', '3000000');
      await tapText(t, 'Tax', last: true);
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tapText(t, 'Loans');
      await typeValue(t, 'Loan amount', '3100000');
      await t.pump(const Duration(seconds: 7));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('nothing is offered on the loan page before the person puts in a loan', (t) async {
      await setUpPhone(t);
      await openPage(t, 'EMI Calculator');
      await t.pump(const Duration(seconds: 30));
      await tapText(t, 'Car');
      await t.pump(const Duration(seconds: 30));
      expect(find.byType(BottomSheet), findsNothing);
      await tapText(t, 'Home');
      await typeValue(t, 'Loan amount', '3000000');
      await t.pump(const Duration(seconds: 7));
      await t.pumpAndSettle();
      // One more EMI a year on 30 lakh at 8.5% for 20 years, worked out apart.
      expect(find.textContaining('saves ₹6,17,484 in interest'), findsOneWidget);
    });
  });

  group('PDFs', () {
    Future<void> press(WidgetTester t) async {
      await t.ensureVisible(find.text('Share PDF'));
      await t.pumpAndSettle();
      await t.tap(find.text('Share PDF'));
      // Real file work needs real time.
      for (int i = 0; i < 200; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 20));
        if (i > 20 && find.text('Making your PDF…').evaluate().isEmpty) break;
      }
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }

    testWidgets('two quick taps share once and count once', (t) async {
      await setUpPhone(t);
      await openPage(t, 'SIP Calculator');
      await t.ensureVisible(find.text('Share PDF'));
      await t.pumpAndSettle();
      await t.tap(find.text('Share PDF'));
      await press(t);
      expect(share.log, hasLength(1));
      expect(await NudgeService.getPdfCountThisMonth(), 1);
    });

    testWidgets('a share menu that can’t open says so', (t) async {
      await setUpPhone(t, height: 2000);
      await openPage(t, 'Tax result');
      share.fails = true;
      await tapText(t, 'Share');
      expect(find.textContaining('Couldn’t open the share menu'), findsOneWidget);
    });

    testWidgets('one counts only after it was shared; the fourth is explained every time', (t) async {
      await setUpPhone(t);
      await openPage(t, 'SIP Calculator');
      share.fails = true;
      await press(t);
      expect(find.textContaining('It hasn’t been counted'), findsOneWidget);
      expect(await NudgeService.getPdfCountThisMonth(), 0);
      share
        ..fails = false
        ..status = ShareResultStatus.dismissed;
      await press(t);
      expect(await NudgeService.getPdfCountThisMonth(), 0);
      share.status = ShareResultStatus.success;
      await press(t);
      expect(find.text('Free PDFs left this month: 2.'), findsOneWidget);
      expect(await NudgeService.getPdfCountThisMonth(), 1);
      await NudgeService.incrementPdfCount();
      await NudgeService.incrementPdfCount();
      for (int i = 0; i < 2; i++) {
        await press(t);
        await t.pumpAndSettle();
        expect(find.text('Your 3 free PDFs this month are used'), findsOneWidget);
        expect(find.textContaining('You get 3 more on 1 '), findsOneWidget);
        await tapText(t, 'Maybe later');
      }
      final file = share.log.last.files!.single;
      expect(File(file.path).readAsBytesSync().take(5), '%PDF-'.codeUnits);
    });
  });

  test('ads: test numbers outside the store build, and a careful guess about consent', () {
    expect(AdService.bannerAdUnitId, startsWith('ca-app-pub-3940256099942544/'));
    expect(kReleaseMode, isFalse);
    const india = Duration(hours: 5, minutes: 30);
    expect(AdService.mayNeedConsent('IN', india), isFalse);
    expect(AdService.mayNeedConsent('DE', india), isTrue);
    expect(AdService.mayNeedConsent('IN', const Duration(hours: 1)), isTrue);
    expect(AdService.mayNeedConsent('US', const Duration(hours: -5)), isFalse);
  });

  test('the version in the app is the one in pubspec.yaml, with a build number', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    final parts = line.split(':').last.trim().split('+');
    expect(parts.first, AppInfo.version);
    expect(int.parse(parts.last), greaterThan(1));
  });
}
