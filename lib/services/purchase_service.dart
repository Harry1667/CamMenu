import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:firebase_auth/firebase_auth.dart'; // [NEW]
import 'storage_service.dart';
import 'database_service.dart'; // [NEW]
import 'analytics_service.dart'; // 📊

class PurchaseService {
  // Singleton — multiple instances would each subscribe to the IAP purchase
  // stream, causing every purchase callback (and every wallet credit) to fire
  // once per instance. Buying 30 credits would deliver 30 × N.
  static final PurchaseService _instance = PurchaseService._internal();
  factory PurchaseService() => _instance;
  PurchaseService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  final StorageService _storageService = StorageService();
  final DatabaseService _dbService = DatabaseService(); // [NEW]
  final FirebaseAuth _auth = FirebaseAuth.instance; // [NEW]

  // Product IDs
  static const String dailyPassId = 'com.gomiigo.CamMenuApp.DailyPass.v2';
  static const String weeklyPassId = 'com.gomiigo.CamMenuApp.Weeklypass';
  static const String monthlyPassId = 'com.gomiigo.CamMenuApp.MonthlyTravelPass';
  static const String annualPassId = 'com.gomiigo.CamMenuApp.AnnualPass';
  static const String lifetimeId = 'com.gomiigo.CamMenuApp.LifetimeAccess.v2';
  static const String scanCredits10Id = 'com.gomiigo.CamMenuApp.ScanCredits10.v2';
  static const String scanCredits30Id = 'com.gomiigo.CamMenuApp.ScanCredits30.v2';

  static const List<String> _productIds = [
    dailyPassId,
    weeklyPassId,
    monthlyPassId,
    annualPassId,
    lifetimeId,
    scanCredits10Id,
    scanCredits30Id,
  ];

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Function? onPurchaseCompleted; // Callback on successful purchase
  Function(String reason)? onPurchaseError; // Callback on failed/cancelled purchase
  bool _initialized = false;

  // Diagnostics surfaced to the paywall so we can explain "why is it empty".
  bool storeAvailable = true;
  List<String> lastNotFoundIds = const [];
  String? lastQueryError;

  Future<void> init() async {
    // Idempotent — calling init() a second time (e.g. every time the paywall
    // opens) must not re-run restorePurchases, otherwise every past
    // subscription receipt is replayed and we'd push the expiry forward to
    // "now + duration" on every paywall open, effectively granting a free
    // extension every time the user looks at the paywall.
    if (_initialized) return;

    final available = await _iap.isAvailable();
    storeAvailable = available;
    if (!available) {
      print("[PurchaseService] Store not available");
      return;
    }

    _subscription ??= _iap.purchaseStream.listen(
      (purchaseDetailsList) {
        _listenToPurchaseUpdated(purchaseDetailsList);
      },
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        print("[PurchaseService] Error: $error");
      },
    );

    // 自動續訂：App 啟動時向 Apple 確認訂閱狀態
    await _iap.restorePurchases();
    _initialized = true;
  }

  Future<List<ProductDetails>> getProducts() async {
    final available = await _iap.isAvailable();
    storeAvailable = available;
    if (!available) {
      lastQueryError = 'store_unavailable';
      lastNotFoundIds = List<String>.from(_productIds);
      return [];
    }

    try {
      final response = await _iap.queryProductDetails(_productIds.toSet());
      lastNotFoundIds = response.notFoundIDs;
      lastQueryError = response.error?.message;

      if (response.notFoundIDs.isNotEmpty) {
        print("[PurchaseService] Products not found: ${response.notFoundIDs}");
      }
      if (response.error != null) {
        print("[PurchaseService] Query error: ${response.error}");
      }
      print("[PurchaseService] Products loaded: ${response.productDetails.map((p) => p.id).toList()}");

      var products = response.productDetails;
      products.sort((a, b) => a.price.compareTo(b.price));
      return products;
    } catch (e) {
      lastQueryError = e.toString();
      lastNotFoundIds = List<String>.from(_productIds);
      print("[PurchaseService] queryProductDetails threw: $e");
      return [];
    }
  }

  Future<void> buyNonConsumable(ProductDetails productDetails) async {
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);
    _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> buyConsumable(ProductDetails productDetails) async {
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);
    _iap.buyConsumable(purchaseParam: purchaseParam, autoConsume: true);
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  void _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) async {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        print("[PurchaseService] Purchase Pending...");
      } else if (purchaseDetails.status == PurchaseStatus.canceled) {
        // User dismissed Apple's purchase sheet. Paywall needs to know so it
        // can stop spinning and let the user actually leave the screen.
        print("[PurchaseService] Purchase Canceled by user");
        onPurchaseError?.call('canceled');
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
           print("[PurchaseService] Purchase Error: ${purchaseDetails.error}");
           final planId = _resolvePlanId(purchaseDetails.productID);
           AnalyticsService().logPurchaseFailed(
             planId: planId,
             reason: purchaseDetails.error?.message ?? 'unknown',
           );
           // Same as canceled — paywall needs to recover from the spinner.
           onPurchaseError?.call(purchaseDetails.error?.message ?? 'error');
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
                   purchaseDetails.status == PurchaseStatus.restored) {
           // Consumable credits must NEVER be re-delivered on restore: each
           // restored receipt would call addWalletPoints again, multiplying
           // the user's balance every time the app launches or they tap
           // "Restore Purchases".
           final isConsumable = purchaseDetails.productID == scanCredits10Id ||
                                purchaseDetails.productID == scanCredits30Id;
           if (purchaseDetails.status == PurchaseStatus.restored && isConsumable) {
             print("[PurchaseService] Skip restored consumable: ${purchaseDetails.productID}");
           } else {
             print("[PurchaseService] Purchase Success/Restored: ${purchaseDetails.productID}");
             final planId = _resolvePlanId(purchaseDetails.productID);
             AnalyticsService().logPurchaseSuccess(planId: planId);
             await _deliverProduct(purchaseDetails);
           }
        }
        
        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      }
    }
  }

  Future<void> _deliverProduct(PurchaseDetails purchaseDetails) async {
    final id = purchaseDetails.productID;
    final now = DateTime.now();

    Duration? durationToAdd;
    String? subType;
    bool isCredits = false;
    int creditsToAdd = 0;

    if (id == dailyPassId) {
      durationToAdd = const Duration(hours: 24);
      subType = 'daily';
      print("[PurchaseService] Daily Pass activated");
    } else if (id == weeklyPassId) {
      durationToAdd = const Duration(days: 7);
      subType = 'weekly';
      print("[PurchaseService] Weekly Pass activated");
    } else if (id == monthlyPassId) {
      durationToAdd = const Duration(days: 30);
      subType = 'monthly';
      print("[PurchaseService] Monthly Pass activated");
    } else if (id == annualPassId) {
      durationToAdd = const Duration(days: 365);
      subType = 'annual';
      print("[PurchaseService] Annual Pass activated");
    } else if (id == lifetimeId) {
      durationToAdd = const Duration(days: 36500); // ~100 years
      subType = 'lifetime';
      print("[PurchaseService] Lifetime Access activated");
    } else if (id == scanCredits10Id) {
      isCredits = true;
      creditsToAdd = 10;
      print("[PurchaseService] Scan Credits +10 activated");
    } else if (id == scanCredits30Id) {
      isCredits = true;
      creditsToAdd = 30;
      print("[PurchaseService] Scan Credits +30 activated");
    }

    if (isCredits) {
      await _storageService.addWalletPoints(creditsToAdd);
    } else if (durationToAdd != null && subType != null) {
      final newExpiry = now.add(durationToAdd);
      await _storageService.setProExpiration(newExpiry);
      await _storageService.saveSubscriptionType(subType);
      print("[PurchaseService] Extended Access to $newExpiry");

      // Cloud sync intentionally fire-and-forget. Previously this was
      // awaited inside the callback path, so a slow Firestore write held
      // up onPurchaseCompleted — the paywall stayed in its loading spinner
      // for as long as the network took, and on real network failure the
      // user was stranded forever. Local state is what gates Pro access;
      // the cloud copy is just a multi-device convenience and can lag.
      final user = _auth.currentUser;
      if (user != null) {
        _dbService.updateUserSubscription(
           user.uid,
           isPro: true,
           expirationDate: newExpiry,
           subscriptionType: subType,
        );
      }
    }

    if (onPurchaseCompleted != null) {
      onPurchaseCompleted!();
    }
  }
  
  void dispose() {
    _subscription?.cancel();
  }

  /// Product ID 轉換為方案名稱
  String _resolvePlanId(String productId) {
    if (productId == dailyPassId) return 'daily';
    if (productId == weeklyPassId) return 'weekly';
    if (productId == monthlyPassId) return 'monthly';
    if (productId == annualPassId) return 'annual';
    if (productId == lifetimeId) return 'lifetime';
    if (productId == scanCredits10Id) return 'credits_10';
    if (productId == scanCredits30Id) return 'credits_30';
    return productId;
  }
}
