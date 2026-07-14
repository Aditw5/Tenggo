import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/auth_controller.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(ref.watch(apiClientProvider));
});

final billingControllerProvider =
    StateNotifierProvider<BillingController, BillingState>((ref) {
      final controller = BillingController(
        ref: ref,
        repository: ref.watch(billingRepositoryProvider),
      );
      ref.onDispose(controller.dispose);
      controller.loadProducts();
      return controller;
    });

class BillingState {
  const BillingState({
    this.loading = true,
    this.processing = false,
    this.storeAvailable = false,
    this.products = const [],
    this.notFoundProductIds = const [],
    this.error,
    this.message,
  });

  final bool loading;
  final bool processing;
  final bool storeAvailable;
  final List<ProductDetails> products;
  final List<String> notFoundProductIds;
  final String? error;
  final String? message;

  ProductDetails? get monthlyProduct =>
      _findProduct(AppConfig.premiumMonthlyProductId);
  ProductDetails? get yearlyProduct =>
      _findProduct(AppConfig.premiumYearlyProductId);

  ProductDetails? _findProduct(String id) {
    for (final product in products) {
      if (product.id == id) {
        return product;
      }
    }
    return null;
  }

  BillingState copyWith({
    bool? loading,
    bool? processing,
    bool? storeAvailable,
    List<ProductDetails>? products,
    List<String>? notFoundProductIds,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return BillingState(
      loading: loading ?? this.loading,
      processing: processing ?? this.processing,
      storeAvailable: storeAvailable ?? this.storeAvailable,
      products: products ?? this.products,
      notFoundProductIds: notFoundProductIds ?? this.notFoundProductIds,
      error: clearError ? null : error ?? this.error,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}

class BillingRepository {
  BillingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> verifyPurchase({
    required String authToken,
    required PurchaseDetails purchase,
  }) async {
    await _apiClient
        .dio(token: authToken)
        .post(
          '/purchases/verify',
          data: {
            'platform': _platform,
            'productId': purchase.productID,
            'purchaseId': purchase.purchaseID,
            'purchaseToken': purchase.verificationData.serverVerificationData,
            'transactionDate': purchase.transactionDate,
            'verificationSource': purchase.verificationData.source,
          },
        );
  }

  String get _platform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return defaultTargetPlatform.name;
    }
  }
}

class BillingController extends StateNotifier<BillingState> {
  BillingController({required Ref ref, required BillingRepository repository})
    : _ref = ref,
      _repository = repository,
      super(const BillingState()) {
    _purchaseSubscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        state = state.copyWith(
          processing: false,
          error: error.toString(),
          clearMessage: true,
        );
      },
    );
  }

  final Ref _ref;
  final BillingRepository _repository;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  Future<void> loadProducts() async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);

    final available = await _iap.isAvailable();
    if (!available) {
      state = state.copyWith(
        loading: false,
        storeAvailable: false,
        error: 'Google Play Billing belum tersedia di perangkat ini.',
      );
      return;
    }

    final response = await _iap.queryProductDetails({
      AppConfig.premiumMonthlyProductId,
      AppConfig.premiumYearlyProductId,
    });

    state = state.copyWith(
      loading: false,
      storeAvailable: true,
      products: response.productDetails,
      notFoundProductIds: response.notFoundIDs,
      error: response.error?.message,
    );
  }

  Future<void> purchase(String productId) async {
    ProductDetails? product;
    for (final item in state.products) {
      if (item.id == productId) {
        product = item;
        break;
      }
    }
    if (product == null) {
      state = state.copyWith(
        error: 'Produk belum tersedia. Cek konfigurasi Play Console.',
      );
      return;
    }

    state = state.copyWith(
      processing: true,
      clearError: true,
      clearMessage: true,
    );
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  Future<void> restorePurchases() async {
    state = state.copyWith(
      processing: true,
      clearError: true,
      clearMessage: true,
    );
    await _iap.restorePurchases();
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(
            processing: true,
            message: 'Pembayaran sedang diproses.',
            clearError: true,
          );
          break;
        case PurchaseStatus.error:
          state = state.copyWith(
            processing: false,
            error: purchase.error?.message ?? 'Pembelian gagal.',
            clearMessage: true,
          );
          break;
        case PurchaseStatus.canceled:
          state = state.copyWith(
            processing: false,
            message: 'Pembelian dibatalkan.',
            clearError: true,
          );
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyAndComplete(purchase);
          break;
      }
    }
  }

  Future<void> _verifyAndComplete(PurchaseDetails purchase) async {
    try {
      final token = _ref.read(authControllerProvider).token;
      if (token == null) {
        throw StateError('Sesi login tidak tersedia.');
      }

      await _repository.verifyPurchase(authToken: token, purchase: purchase);
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
      await _ref.read(authControllerProvider.notifier).reloadSession();
      state = state.copyWith(
        processing: false,
        message: 'Premium berhasil diaktifkan.',
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        processing: false,
        error: error.toString().replaceFirst('Exception: ', ''),
        clearMessage: true,
      );
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
