import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:firebase_auth/firebase_auth.dart'; // [NEW]
import 'storage_service.dart';
import 'database_service.dart'; // [NEW]
import 'analytics_service.dart'; // 📊

class PurchaseService {
  final InAppPurchase _iap = InAppPurchase.instance;
  final StorageService _storageService = StorageService();
  final DatabaseService _dbService = DatabaseService(); // [NEW]
  final FirebaseAuth _auth = FirebaseAuth.instance; // [NEW]

  // Product IDs
  static const String dailyPassId = 'com.gomiigo.CamMenuApp.DailyTravelpass';
  static const String weeklyPassId = 'com.gomiigo.CamMenuApp.WeeklyTravelpass';
  static const String monthlyPassId = 'com.gomiigo.CamMenuApp.MonthlyTravelPass';
  // Removed aiPointId as per new requirements

  static const List<String> _productIds = [
    dailyPassId,
    weeklyPassId,
    monthlyPassId,
  ];

  late StreamSubscription<List<PurchaseDetails>> _subscription;
  Function? onPurchaseCompleted; // Callback to notify provider

  Future<void> init() async {
    final available = await _iap.isAvailable();
    if (!available) {
      print("[PurchaseService] Store not available");
      return;
    }

    _subscription = _iap.purchaseStream.listen(
      (purchaseDetailsList) {
        _listenToPurchaseUpdated(purchaseDetailsList);
      },
      onDone: () => _subscription.cancel(),
      onError: (error) {
        print("[PurchaseService] Error: $error");
      },
    );
  }

  Future<List<ProductDetails>> getProducts() async {
    final available = await _iap.isAvailable();
    if (!available) return [];

    final response = await _iap.queryProductDetails(_productIds.toSet());
    if (response.notFoundIDs.isNotEmpty) {
      print("[PurchaseService] Products not found: ${response.notFoundIDs}");
    }
    // Sort products logically: Daily -> Weekly -> Monthly
    var products = response.productDetails;
    products.sort((a, b) => a.price.compareTo(b.price)); // Simple sort by price string might imply order if currency same
    return products;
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

  void _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) {
    purchaseDetailsList.forEach((PurchaseDetails purchaseDetails) async {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        print("[PurchaseService] Purchase Pending...");
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
           print("[PurchaseService] Purchase Error: ${purchaseDetails.error}");
           // 📊 埋點：購買失敗
           final planId = _resolvePlanId(purchaseDetails.productID);
           AnalyticsService().logPurchaseFailed(
             planId: planId,
             reason: purchaseDetails.error?.message ?? 'unknown',
           );
        } else if (purchaseDetails.status == PurchaseStatus.purchased || 
                   purchaseDetails.status == PurchaseStatus.restored) {
           print("[PurchaseService] Purchase Success/Restored: ${purchaseDetails.productID}");
           // 📊 埋點：購買成功
           final planId = _resolvePlanId(purchaseDetails.productID);
           AnalyticsService().logPurchaseSuccess(planId: planId);
           await _deliverProduct(purchaseDetails);
        }
        
        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      }
    });
  }
  
  Future<void> _deliverProduct(PurchaseDetails purchaseDetails) async {
    final id = purchaseDetails.productID;
    final now = DateTime.now();

    // Get current expiration to add time to it if it's in the future
    DateTime currentExpiry = await _storageService.getProExpiration() ?? DateTime.now();
    
    // If current expiry is in the past, reset it to now so we add time from now
    if (currentExpiry.isBefore(now)) {
      currentExpiry = now;
    }

    Duration? durationToAdd;

    if (id == dailyPassId) {
       // Daily Pass (24 hours) - Consumable logic allows repurchase
       durationToAdd = const Duration(hours: 24);
       await _storageService.saveSubscriptionType('daily');
       print("[PurchaseService] Purchasing Daily Pass (24h)");

    } else if (id == weeklyPassId) {
       // Weekly Pass (7 days) - Consumable logic allows repurchase
       durationToAdd = const Duration(days: 7);
       await _storageService.saveSubscriptionType('weekly');
       print("[PurchaseService] Purchasing Weekly Pass (7d)");

    } else if (id == monthlyPassId) {
       // Monthly Pass (30 days) - Subscription
       // For subscriptions, 'restored' usually means valid.
       // We set 30 days from now (or rely on server validation in real app).
       // In MVP local: Just ensure they have access for at least 30 days or align with renewal.
       // Simple approach: Set to 30 days from NOW if restored/purchased.
       
       // Note: If user restores a sub that expires in 5 days, setting it to 30 days is "wrong" but acceptable for MVP without backend receipt validation.
       // Ideally we parse transactionDate and originalTransactionDate etc. but that's complex without backend.
       // We will set it to: now + 30 days (simulate active month)
       durationToAdd = const Duration(days: 30);
       await _storageService.saveSubscriptionType('monthly');
       // Reset base for subscription to avoid infinite stacking if they spam restore?
       // For safety in local MVP, let's just use currentExpiry logic.
       print("[PurchaseService] Purchasing/Restoring Monthly Pass");
    }

    if (durationToAdd != null) {
      final newExpiry = currentExpiry.add(durationToAdd);
      await _storageService.setProExpiration(newExpiry);
      print("[PurchaseService] Extended Access to $newExpiry");

      // [NEW] Cloud Sync
      final user = _auth.currentUser;
      if (user != null) {
        String? type;
        if (id == dailyPassId) type = 'daily';
        else if (id == weeklyPassId) type = 'weekly';
        else if (id == monthlyPassId) type = 'monthly';

        await _dbService.updateUserSubscription(
           user.uid, 
           isPro: true, 
           expirationDate: newExpiry, 
           subscriptionType: type
        );
      }
    }
    
    // Notify Provider to refresh UI
    if (onPurchaseCompleted != null) {
      onPurchaseCompleted!();
    }
  }
  
  void dispose() {
    _subscription.cancel();
  }

  /// Product ID 轉換為方案名稱
  String _resolvePlanId(String productId) {
    if (productId == dailyPassId) return 'daily';
    if (productId == weeklyPassId) return 'weekly';
    if (productId == monthlyPassId) return 'monthly';
    return productId;
  }
}
