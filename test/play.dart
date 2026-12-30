import 'package:fincalc_pro/screens/premium_screen.dart';
import 'package:fincalc_pro/services/purchase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'support.dart';

BillingResultWrapper _result(BillingResponse r) => BillingResultWrapper(responseCode: r, debugMessage: '');

/// Stands in for the Google Play service on the phone, under Google's own
/// payment package. No real payment can happen here.
class FakePlay implements BillingClient {
  FakePlay(this._listener, this.up);
  final PurchasesUpdatedListener _listener;
  bool up, _connected = false;
  int launches = 0, acknowledged = 0;
  BillingResponse launch = BillingResponse.ok;
  List<PurchaseWrapper> owned = [];

  /// What Google Play sends when its payment window closes.
  void answer(BillingResponse r, [List<PurchaseWrapper> purchases = const []]) =>
      _listener(PurchasesResultWrapper(responseCode: r, billingResult: _result(r), purchasesList: purchases));

  @override
  Future<bool> isReady() async => _connected;

  @override
  Future<ProductDetailsResponseWrapper> queryProductDetails({required List<ProductWrapper> productList}) async =>
      ProductDetailsResponseWrapper(billingResult: _result(BillingResponse.ok), productDetailsList: [
        if (productList.first.productType == ProductType.inapp)
          const ProductDetailsWrapper(
              description: '',
              name: 'Premium',
              title: 'Premium',
              productId: 'fincalc_pro_premium',
              productType: ProductType.inapp,
              oneTimePurchaseOfferDetails: OneTimePurchaseOfferDetailsWrapper(
                  formattedPrice: '₹149.00', priceAmountMicros: 149000000, priceCurrencyCode: 'INR')),
      ]);

  @override
  Future<PurchasesResultWrapper> queryPurchases(ProductType type) async {
    final r = _connected ? BillingResponse.ok : BillingResponse.serviceDisconnected;
    return PurchasesResultWrapper(
        responseCode: r, billingResult: _result(r), purchasesList: type == ProductType.inapp && _connected ? owned : []);
  }

  @override
  Future<BillingResultWrapper> acknowledgePurchase(String purchaseToken) async {
    acknowledged++;
    return _result(BillingResponse.ok);
  }

  @override
  Future<void> endConnection() async => _connected = false;

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName == #startConnection) {
      _connected = up;
      return Future<BillingResultWrapper>.value(_result(up ? BillingResponse.ok : BillingResponse.billingUnavailable));
    }
    if (call.memberName == #launchBillingFlow) {
      launches++;
      return Future<BillingResultWrapper>.value(_result(launch));
    }
    return super.noSuchMethod(call);
  }
}

PurchaseWrapper bought({bool waiting = false}) => PurchaseWrapper(
    orderId: 'x',
    packageName: 'p',
    purchaseTime: 0,
    purchaseToken: 't',
    signature: '',
    products: const ['fincalc_pro_premium'],
    isAutoRenewing: false,
    originalJson: '{}',
    isAcknowledged: false,
    purchaseState: waiting ? PurchaseStateWrapper.pending : PurchaseStateWrapper.purchased);

/// The Premium page on a phone with Google's own package.
Future<FakePlay> openPlay(WidgetTester t, {bool up = true}) async {
  late FakePlay play;
  await setUpPhone(t, height: 2000);
  final manager = BillingClientManager(billingClientFactory: (listener, _) => play = FakePlay(listener, up));
  InAppPurchasePlatform.instance = InAppPurchaseAndroidPlatform(manager: manager);
  InAppPurchasePlatformAddition.instance = InAppPurchaseAndroidPlatformAddition(manager);
  await t.pumpWidget(frame(const PremiumScreen()));
  await PurchaseService().sync();
  await t.pumpAndSettle();
  return play;
}
