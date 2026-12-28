import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Non-consumable one-time Pro upgrade (¥600):
/// 1. Permanently removes all ads
/// 2. Unlocks CSV / JSON backup & restore
///
/// All donation logging, badges, 47-prefecture map, share cards, and widgets
/// remain 100% free without limits.
class ProController extends ChangeNotifier {
  ProController({bool enableStoreListener = true})
      : _enableStoreListener = enableStoreListener;

  static const String productId = 'com.hikuzawa.kenketsulog.pro';
  static const String fallbackPriceLabel = '¥600';
  static const String _prefKeyPro = 'kenketsu_log_pro_unlocked';

  final bool _enableStoreListener;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _isPro = false;
  bool _isBusy = false;
  bool _storeAvailable = false;
  ProductDetails? _productDetails;
  String? _statusMessage;

  bool get isPro => _isPro;
  bool get isBusy => _isBusy;
  bool get storeAvailable => _storeAvailable;
  String get priceLabel => _productDetails?.price ?? fallbackPriceLabel;
  String? get statusMessage => _statusMessage;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_prefKeyPro) ?? false;
    notifyListeners();

    if (!_enableStoreListener || kIsWeb) return;
    try {
      final iap = InAppPurchase.instance;
      _storeAvailable = await iap.isAvailable();
      if (!_storeAvailable) {
        notifyListeners();
        return;
      }
      _subscription = iap.purchaseStream.listen(
        _handlePurchases,
        onError: (Object error) {
          _isBusy = false;
          _statusMessage = '購入状態の確認に失敗しました。時間をおいて再度お試しください。';
          notifyListeners();
        },
      );
      final response = await iap.queryProductDetails({productId});
      if (response.productDetails.isNotEmpty) {
        _productDetails = response.productDetails.first;
      }
      notifyListeners();
    } catch (_) {
      _storeAvailable = false;
      notifyListeners();
    }
  }

  Future<void> buyPro() async {
    if (_isPro || _isBusy) return;
    if (!_enableStoreListener || kIsWeb) {
      _statusMessage = 'ストアに接続できませんでした。実機またはTestFlightでお試しください。';
      notifyListeners();
      return;
    }
    _isBusy = true;
    _statusMessage = null;
    notifyListeners();
    try {
      final iap = InAppPurchase.instance;
      if (_productDetails == null) {
        final response = await iap.queryProductDetails({productId});
        if (response.productDetails.isNotEmpty) {
          _productDetails = response.productDetails.first;
        }
      }
      final product = _productDetails;
      if (product == null) {
        _isBusy = false;
        _statusMessage = 'App Store から商品情報を取得できませんでした。通信状況をご確認ください。';
        notifyListeners();
        return;
      }
      final param = PurchaseParam(productDetails: product);
      await iap.buyNonConsumable(purchaseParam: param);
    } catch (_) {
      _isBusy = false;
      _statusMessage = '購入手続きを開始できませんでした。再度お試しください。';
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (_isBusy) return;
    if (!_enableStoreListener || kIsWeb) {
      _statusMessage = '復元機能は App Store 接続環境で利用できます。';
      notifyListeners();
      return;
    }
    _isBusy = true;
    _statusMessage = null;
    notifyListeners();
    try {
      await InAppPurchase.instance.restorePurchases();
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (_isBusy) {
          _isBusy = false;
          _statusMessage ??= _isPro
              ? 'Pro版を復元しました。'
              : '復元対象の購入履歴が見つかりませんでした。';
          notifyListeners();
        }
      });
    } catch (_) {
      _isBusy = false;
      _statusMessage = '購入の復元に失敗しました。';
      notifyListeners();
    }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> detailsList) async {
    for (final details in detailsList) {
      if (details.productID != productId) continue;
      switch (details.status) {
        case PurchaseStatus.pending:
          _isBusy = true;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _unlockPro();
          _isBusy = false;
          _statusMessage = details.status == PurchaseStatus.restored
              ? 'Pro版を復元しました！ありがとうございます。'
              : 'Pro版を有効にしました！応援ありがとうございます。';
        case PurchaseStatus.error:
          _isBusy = false;
          _statusMessage = '購入処理でエラーが発生しました。再度お試しください。';
        case PurchaseStatus.canceled:
          _isBusy = false;
          _statusMessage = '購入がキャンセルされました。';
      }
      if (details.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(details);
      }
      notifyListeners();
    }
  }

  Future<void> _unlockPro() async {
    _isPro = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyPro, true);
  }

  @visibleForTesting
  Future<void> setProForTesting(bool value) async {
    _isPro = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyPro, value);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
