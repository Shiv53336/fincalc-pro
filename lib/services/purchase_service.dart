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

  InAppPurchase get _store => InAppPurchase.instance;

  @visibleForTesting
  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _ownedAnswer = null;
    busy.value = false;
    price.value = '₹99';
  }

  /// Asks Google Play every time, because it may have been updating or signed
  /// out when the app opened.
  Future<bool> _connect() async {
    try {
      _subscription ??= _store.purchaseStream.listen(_onPurchases, onError: (_) {});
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
  Future<bool?> _askOwned() async {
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
      if (!started) showMessage(unreachable);
    } catch (_) {
      showMessage(unreachable);
    } finally {
      busy.value = false;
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
      showMessage(owned ?? false ? restored : nothingToRestore);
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
      answer.complete(mine.any((p) => !_isPending(p)));
      await _finish(mine);
      return;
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
