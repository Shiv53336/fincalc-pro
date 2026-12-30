import 'dart:async';
import 'dart:io';
import 'package:fincalc_pro/constants/colors.dart';
import 'package:fincalc_pro/engine/tax_input.dart';
import 'package:fincalc_pro/main.dart';
import 'package:fincalc_pro/screens/premium_screen.dart';
import 'package:fincalc_pro/screens/privacy_screen.dart';
import 'package:fincalc_pro/screens/settings_screen.dart';
import 'package:fincalc_pro/screens/smart_optimizer_screen.dart';
import 'package:fincalc_pro/screens/tax_results_screen.dart';
import 'package:fincalc_pro/screens/tools.dart';
import 'package:fincalc_pro/screens/welcome_screen.dart';
import 'package:fincalc_pro/services/app_settings.dart';
import 'package:fincalc_pro/services/messenger.dart';
import 'package:fincalc_pro/services/premium_manager.dart';
import 'package:fincalc_pro/services/purchase_service.dart';
import 'package:fincalc_pro/widgets/shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for Google Play.
class FakeStore extends InAppPurchasePlatform with MockPlatformInterfaceMixin {
  bool up = true, hasProduct = true, answersRestore = true;
  bool owned = false;
  String price = '₹149.00';
  int buys = 0, finished = 0;
  StreamController<List<PurchaseDetails>> _c = StreamController.broadcast();

  void reset() {
    _c = StreamController.broadcast();
    up = hasProduct = answersRestore = true;
    owned = false;
    price = '₹149.00';
    buys = finished = 0;
  }

  PurchaseDetails _purchase(PurchaseStatus s) => PurchaseDetails(
      productID: 'fincalc_pro_premium',
      verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: ''),
      transactionDate: '0',
      status: s)
    ..pendingCompletePurchase = s == PurchaseStatus.purchased;

  void send(PurchaseStatus s) => _c.add([_purchase(s)]);

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _c.stream;
  @override
  Future<bool> isAvailable() async => up;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async => ProductDetailsResponse(
      notFoundIDs: hasProduct ? [] : ids.toList(),
      productDetails: [
        if (hasProduct)
          ProductDetails(
              id: 'fincalc_pro_premium', title: 'Premium', description: '', price: price, rawPrice: 149, currencyCode: 'INR'),
      ]);
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    buys++;
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => finished++;
  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    if (answersRestore) _c.add([if (owned) _purchase(PurchaseStatus.restored)]);
  }
}

/// Stands in for the phone's share menu.
class FakeShare extends SharePlatform with MockPlatformInterfaceMixin {
  final List<ShareParams> log = [];
  ShareResultStatus status = ShareResultStatus.success;
  bool fails = false;
  @override
  Future<ShareResult> share(ShareParams params) async {
    if (fails) throw Exception('no app to share with');
    log.add(params);
    return ShareResult('', status);
  }
}

class FakePath extends PathProviderPlatform with MockPlatformInterfaceMixin {
  static final Directory dir = Directory.systemTemp.createTempSync('fincalc');
  @override
  Future<String?> getTemporaryPath() async => dir.path;
}

final FakeStore store = FakeStore();
final FakeShare share = FakeShare();

const TaxInput sampleTax =
    TaxInput(salary: 1800000, investments: 150000, healthFamily: 25000, other: 40000, savingsInterest: 8000);

/// Every page of the app, by name.
final Map<String, Widget Function()> pages = {
  'Welcome': () => const WelcomeScreen(),
  'Home': () => const MainNavigationScreen(),
  for (final t in allTools) t.name: () => Builder(builder: t.open),
  'Tax result': () => const TaxResultsScreen(input: sampleTax),
  'Tax tips from the result': () => const SmartTaxOptimiserScreen(input: sampleTax),
  'Premium': () => const PremiumScreen(),
  'Settings': () => const SettingsScreen(),
  'Privacy': () => const PrivacyScreen(),
};

bool _fontsLoaded = false;

/// Real letters in place of the test font's boxes, so that widths are right.
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  Future<ByteData> read(String path) async => ByteData.sublistView(File(path).readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Bold']) {
    roboto.addFont(read('assets/fonts/Roboto-$w.ttf'));
  }
  await roboto.load();
  final icons = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(icons).existsSync()) await (FontLoader('MaterialIcons')..addFont(read(icons))).load();
}

/// A phone of a given size, with what is stored on it.
Future<void> setUpPhone(WidgetTester t,
    {double width = 360,
    double height = 740,
    double text = 1,
    bool dark = false,
    bool premium = false,
    Map<String, Object> stored = const {}}) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await t.runAsync(loadFonts);
  SharedPreferences.setMockInitialValues(
      {'onboarding_complete': true, 'user_name': 'Asha', if (premium) 'is_premium': true, ...stored});
  await PremiumManager.init();
  await AppSettings.init();
  // The first ask makes the real store register itself, and fail to connect.
  // Do that now, so that it doesn't replace the stand-in later.
  runZonedGuarded(() => InAppPurchase.instance, (_, _) {});
  store.reset();
  PurchaseService().reset();
  share
    ..log.clear()
    ..fails = false
    ..status = ShareResultStatus.success;
  InAppPurchasePlatform.instance = store;
  SharePlatform.instance = share;
  PathProviderPlatform.instance = FakePath();
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, height);
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearAllTestValues();
  });
}

final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();

/// The app's own look around one page.
Widget frame(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigator,
      scaffoldMessengerKey: messengerKey,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: home,
    );

/// Opens a page the way the app does, with a page to go back to.
Future<void> openPage(WidgetTester t, String name) async {
  final page = pages[name]!;
  final bool first = name == 'Welcome' || name == 'Home';
  await t.pumpWidget(frame(first ? page() : const Scaffold()));
  if (!first) {
    unawaited(navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => page())));
  }
  await t.pumpAndSettle();
}

/// Taps a slider's value and types a number.
Future<void> typeValue(WidgetTester t, String label, String text) async {
  final value = find.bySemanticsLabel(RegExp('^Edit ${RegExp.escape(label)}'));
  await t.pumpAndSettle();
  await t.ensureVisible(value);
  await t.pumpAndSettle();
  await t.tap(value);
  await t.pumpAndSettle();
  await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, text);
  await t.tap(find.text('OK'));
  await t.pumpAndSettle();
}

Finder amountBox(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is AmountField && w.label == label), matching: find.byType(TextField));

Future<void> tapText(WidgetTester t, String text, {bool last = false}) async {
  // A box that was just typed in scrolls into view first.
  await t.pumpAndSettle();
  final it = last ? find.text(text).last : find.text(text).first;
  await t.ensureVisible(it);
  await t.pumpAndSettle();
  await t.tap(it);
  await t.pumpAndSettle();
}
