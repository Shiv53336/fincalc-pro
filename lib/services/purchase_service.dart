import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'analytics_service.dart';
import 'messenger.dart';
import 'premium_manager.dart';

class PurchaseService {
  static const String _productId = 'fincalc_pro_premium';
  static final PurchaseService _instance = PurchaseService._();
  factory PurchaseService() => _instance;
  PurchaseService._();

  static const String unreachable = 'Couldn’t reach Google Play. You haven’t been charged. Please try again.';
  static const String waiting = 'Your payment is waiting. Premium will open when it goes through.';
  static const String cancelled = 'Payment cancelled. You haven’t been charged.';
  static const String failed = 'The payment didn’t go through. Please try again.';
  static const String thanks = 'You’re Premium now. Thank you!';
  static const String restored = 'Premium is back on this phone.';
  static const String nothingToRestore = 'No earlier purchase found on this account.';

  /// The price Google Play charges here. Shown everywhere Premium is offered.
  final ValueNotifier<String> price = ValueNotifier('₹99');

  /// True while a purchase or a restore is being set up.
  final ValueNotifier<bool> busy = ValueNotifier(false);

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Completer<bool>? _ownedAnswer;
  Future<bool>? _connecting;
  Future<bool?>? _asking;

  /// Whether the last answer about what is owned held a payment still waiting.
  bool _paymentWaiting = false;

  InAppPurchase get _store => InAppPurchase.instance;

  @visibleForTesting
  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _ownedAnswer = null;
    _connecting = null;
    _asking = null;
    _paymentWaiting = false;
    busy.value = false;
    price.value = '₹99';
  }

  /// Asks Google Play every time, because it may have been updating or signed
  /// out when the app opened.
  Future<bool> _connect() => _connecting ??= _connectNow().whenComplete(() => _connecting = null);

  Future<bool> _connectNow() async {
    try {
      _subscription ??= _store.purchaseStream.listen(_onPurchases, onError: (_) {});
      if (await _store.isAvailable().timeout(const Duration(seconds: 10))) return true;
      if (defaultTargetPlatform != TargetPlatform.android) return false;
      // Google's package connects once and doesn't try again by itself. This is
      // its only call that starts a new connection; it sets the ordinary way of
      // paying, which is what the app uses anyway.
      await _store
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .setBillingChoice(BillingChoiceMode.playBillingOnly)
          .timeout(const Duration(seconds: 10));
      return await _store.isAvailable().timeout(const Duration(seconds: 10));
    } catch (_) {
      return false;
    }
  }

  Future<ProductDetails?> _product() async {
    for (int attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 2));
      try {
        final response = await _store.queryProductDetails({_productId}).timeout(const Duration(seconds: 10));
        if (response.productDetails.isNotEmpty) {
          final product = response.productDetails.first;
          price.value = product.price;
          return product;
        }
      } catch (_) {
        // Try again, then give up below.
      }
    }
    return null;
  }

  /// Runs behind the first screen: gets the price, and checks that Premium is
  /// still owned, so that a refund takes it away again. Without a clear answer
  /// from Google Play nothing changes.
  Future<void> sync() async {
    if (!await _connect()) return;
    await _product();
    // On an iPhone this would ask for the Apple password every time.
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final bool? owned = await _askOwned();
    if (owned != null && owned != PremiumManager.isPremium) await PremiumManager.setPremium(owned);
  }

  /// Whether this account owns Premium. Null when Google Play didn't answer.
  /// Someone who taps Restore while the app is still asking gets that answer.
  Future<bool?> _askOwned() => _asking ??= _askOwnedNow().whenComplete(() => _asking = null);

  Future<bool?> _askOwnedNow() async {
    _paymentWaiting = false;
    final answer = _ownedAnswer = Completer<bool>();
    try {
      await _store.restorePurchases().timeout(const Duration(seconds: 10));
      return await answer.future.timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    } finally {
      _ownedAnswer = null;
    }
  }

  Future<void> buyPremium() async {
    if (busy.value) return;
    busy.value = true;
    try {
      final ProductDetails? product = await _connect() ? await _product() : null;
      if (product == null) return showMessage(unreachable);
      final started = await _store.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));
      // Google Play also refuses when this account has Premium already.
      if (!started) await _giveBack(otherwise: unreachable);
    } catch (_) {
      showMessage(unreachable);
    } finally {
      busy.value = false;
    }
  }

  /// Turns Premium on if this account owns it, and says what came of it.
  Future<void> _giveBack({required String otherwise}) async {
    if (await _askOwned() ?? false) {
      await PremiumManager.setPremium(true);
      showMessage(restored);
    } else {
      showMessage(_paymentWaiting ? waiting : otherwise);
    }
  }

  Future<void> restorePurchases() async {
    if (busy.value) return;
    busy.value = true;
    try {
      if (!await _connect()) return showMessage('Couldn’t reach Google Play. Please try again.');
      final bool? owned = await _askOwned();
      // iPhones send nothing at all when there is nothing to restore.
      if (owned == null && defaultTargetPlatform == TargetPlatform.android) {
        return showMessage('Couldn’t reach Google Play. Please try again.');
      }
      if (owned ?? false) await PremiumManager.setPremium(true);
      showMessage(owned ?? false ? restored : (_paymentWaiting ? waiting : nothingToRestore));
    } finally {
      busy.value = false;
    }
  }

  /// Google Play lists a payment that is still waiting among the owned ones.
  bool _isPending(PurchaseDetails p) =>
      p.status == PurchaseStatus.pending ||
      (p is GooglePlayPurchaseDetails && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.pending);

  Future<void> _onPurchases(List<PurchaseDetails> all) async {
    final mine = all.where((p) => p.productID == _productId).toList();

    final answer = _ownedAnswer;
    if (answer != null && !answer.isCompleted && all.every((p) => p.status == PurchaseStatus.restored)) {
      _paymentWaiting = mine.any(_isPending);
      answer.complete(mine.any((p) => !_isPending(p)));
      await _finish(mine);
      return;
    }

    // Google Play names no product when a payment was cancelled or failed.
    for (final p in all.where((p) => p.productID.isEmpty)) {
      if (p.status == PurchaseStatus.canceled) showMessage(cancelled);
      if (p.status != PurchaseStatus.error) continue;
      if (p.error?.message == BillingResponse.itemAlreadyOwned.toString()) {
        await _giveBack(otherwise: failed);
      } else {
        showMessage(failed);
      }
    }

    for (final purchase in mine) {
      if (_isPending(purchase)) {
        showMessage(waiting, seconds: 8);
        continue;
      }
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final bool isNew = !PremiumManager.isPremium;
          await PremiumManager.setPremium(true);
          if (purchase.status == PurchaseStatus.purchased) {
            await AnalyticsService.logPremiumPurchased();
          } else {
            await AnalyticsService.logPremiumRestored();
          }
          if (isNew) showMessage(thanks);
        case PurchaseStatus.canceled:
          showMessage(cancelled);
        case PurchaseStatus.error:
          showMessage(failed);
        case PurchaseStatus.pending:
          break;
      }
    }
    await _finish(mine);
  }

  Future<void> _finish(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (!p.pendingCompletePurchase || _isPending(p)) continue;
      try {
        await _store.completePurchase(p);
      } catch (_) {
        // Google Play sends the purchase again the next time the app opens.
      }
    }
  }
}
