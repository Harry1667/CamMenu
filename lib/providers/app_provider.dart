
import 'dart:ui';
import 'dart:typed_data';
import 'dart:io';
import 'dart:convert'; // [NEW]
import 'dart:async'; // [NEW] For Timer
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // [NEW]
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../models/menu_item.dart';
import '../models/order_record.dart';
import '../services/storage_service.dart';
import '../services/gemini_service.dart';
import '../services/currency_service.dart';
import '../services/tts_service.dart';
import '../services/purchase_service.dart';
import '../services/ad_service.dart';
import '../services/database_service.dart'; // [NEW]
import '../services/auth_service.dart'; // [NEW]
import '../services/analytics_service.dart'; // 📊 Analytics 埋點
import '../services/config_service.dart'; // 🔥 Remote Config
import 'package:uuid/uuid.dart';

enum AppState {
  home,
  processing,
  ordering,
  review,
  waiterView,
}

class AppProvider with ChangeNotifier, WidgetsBindingObserver {
  final StorageService _storageService = StorageService();
  final GeminiService _geminiService = GeminiService();
  final PurchaseService _purchaseService = PurchaseService(); // [NEW]
  final AdService _adService = AdService();
  final CurrencyService _currencyService = CurrencyService();
  String _targetCurrency = 'TWD';
  Map<String, double> _exchangeRates = {}; 

  // --- State ---
  AppState _currentScreen = AppState.home;
  List<OrderRecord> _history = [];
  ThemeMode _themeMode = ThemeMode.system;
  
  // Current Session State
  List<MenuItem> _currentMenuItems = [];
  List<Uint8List> _currentImageBytes = []; 

  List<String> _currentImagePaths = []; 
  String? _currentScanId; // [NEW] Cloud Doc ID of current scan
  bool _isProcessing = false;
  bool _isViewingHistory = false;
  String? _errorMessage;

  // Budget & Restaurant
  double? _budget;
  String? _restaurantName;
  String? _sessionNotes;

  double? get budget => _budget;
  String? get restaurantName => _restaurantName;
  String? get sessionNotes => _sessionNotes;

  void setBudget(double? amount) {
    _budget = amount;
    notifyListeners();
  }

  void setRestaurantName(String? name) {
    _restaurantName = name?.trim().isEmpty == true ? null : name?.trim();
    notifyListeners();
  }

  void setSessionNotes(String? notes) {
    _sessionNotes = notes?.trim().isEmpty == true ? null : notes?.trim();
    notifyListeners();
  }

  // New Monetization State
  bool _isPro = false;
  DateTime? _proExpirationDate;
  String? _subscriptionType; // 'daily', 'weekly', 'monthly', 'annual', 'lifetime'
  bool _showExpirationAlert = false;
  int _dailyUsage = 0;
  int _scanCredits = 0;
  bool _isInTrial = false;
  int _trialDaysRemaining = 0;
  Timer? _dayCheckTimer;
  StreamSubscription<User?>? _authSubscription;
  VoidCallback? _guestListenerCallback;
  bool _isDisposed = false;

  // --- Getters ---
  AppState get currentScreen => _currentScreen;
  List<OrderRecord> get history => _history;
  ThemeMode get themeMode => _themeMode;

  List<MenuItem> get currentMenuItems => _currentMenuItems;
  List<String> get currentImagePaths => _currentImagePaths;
  List<Uint8List> get currentImageBytes => _currentImageBytes;
  String? get currentScanId => _currentScanId;
  bool get isProcessing => _isProcessing;
  bool get isViewingHistory => _isViewingHistory;
  String? get errorMessage => _errorMessage;
  String get targetCurrency => _targetCurrency;

  // Monetization Getters
  bool get isPro => _isPro;
  DateTime? get proExpirationDate => _proExpirationDate;
  String? get subscriptionType => _subscriptionType;
  bool get showExpirationAlert => _showExpirationAlert;
  int get dailyUsage => _dailyUsage;
  int get scanCredits => _scanCredits;
  bool get isInTrial => _isInTrial;
  int get trialDaysRemaining => _trialDaysRemaining;
  /// 免費用戶每日上限 — 讀取 Remote Config，可從 Firebase 後台遠端調整
  int get dailyLimit => ConfigService().freeDailyLimit;

  // Derived State
  List<MenuItem> get cart => _currentMenuItems.where((i) => i.quantity > 0).toList();
  double get totalAmount => cart.fold(0, (sum, item) => sum + (item.price * item.quantity));
  String get currency => _currentMenuItems.isNotEmpty ? _currentMenuItems.first.currency : '\$';

  AppProvider() {
    _init();
  }

  Future<void> _init() async {
    print("[AppProvider] Initializing...");
    
    // [NEW] Add Lifecycle Observer
    WidgetsBinding.instance.addObserver(this);
    _startDayCheckTimer();

    await _purchaseService.init(); // Init RevenueCat
    await _adService.init(); // Init AdMob
    
    _history = await _storageService.getHistory();
    
    final savedTheme = await _storageService.getThemeMode();
    if (savedTheme == 'dark') _themeMode = ThemeMode.dark;
    else if (savedTheme == 'light') _themeMode = ThemeMode.light;
    else _themeMode = ThemeMode.system;
    
    final savedCurrency = await _storageService.getTargetCurrency();
    if (savedCurrency != null) {
      _targetCurrency = savedCurrency;
    } else {
      // Auto-detect based on Device Locale
      _targetCurrency = _detectCurrencyFromLocale();
      print("[AppProvider] Auto-detected Currency: $_targetCurrency");
    }
    
    // Load Cached Rates/Quota
    final cachedRates = await _storageService.getExchangeRates();
    if (cachedRates != null && cachedRates.isNotEmpty) {
      _exchangeRates = cachedRates;
    }
    
    _refreshRates();
    await _refreshMonetizationStatus();

    // [FIX] Privacy: Ensure we don't load stale history if no one is logged in
    final currentUser = FirebaseAuth.instance.currentUser;
    final isGuest = await _storageService.isGuestMode();
    
    if (currentUser == null && !isGuest) {
      print("[AppProvider] Startup: No User/Guest -> Clearing Stale History");
      await _storageService.clearHistory();
      _history = [];
    } else {
      _history = await _storageService.getHistory();
    }

    try {
      await _geminiService.init();
    } catch (e) {
      print("[AppProvider] Service Init Warning: $e");
    }

    // [NEW] Listen to Auth Changes for Subscription Sync
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((User? user) async {
       if (_isDisposed) return;
       if (user != null) {
         print("[AppProvider] User Logged In: ${user.uid} -> Syncing Subscription...");

         // 0. Sync first_install_date (anti-reinstall trial abuse)
         final localDate = await _storageService.getOrSetFirstInstallDate();
         final firestoreDate = await DatabaseService().getFirstInstallDate(user.uid);
         if (firestoreDate != null && firestoreDate.isBefore(localDate)) {
           await _storageService.setFirstInstallDate(firestoreDate);
           print("[AppProvider] first_install_date restored from Firestore: $firestoreDate");
         } else {
           await DatabaseService().setFirstInstallDate(user.uid, localDate);
         }

         // 1. Fetch from Cloud
         final subData = await DatabaseService().getUserSubscription(user.uid);
         if (subData != null) {
            final bool isPro = subData['is_pro'] ?? false;
            final DateTime? expiry = subData['pro_expiration'];
            final String? type = subData['subscription_type'];
            
            // 2. Update Local Storage if Cloud is fresher or exists
            if (isPro && expiry != null && expiry.isAfter(DateTime.now())) {
               print("[AppProvider] Cloud Subscription Found: $type, Expires: $expiry");
               await _storageService.setProExpiration(expiry);
               if (type != null) await _storageService.saveSubscriptionType(type);
            }
         }
         
         // 4. Sync Daily Usage
         final usageData = await DatabaseService().getUserDailyUsage(user.uid);
         if (usageData != null) {
            final int cloudUsage = usageData['daily_usage'] ?? 0;
            final String? cloudDate = usageData['last_usage_date'];
            final String todayStr = DateTime.now().toIso8601String().split('T')[0];
            
            if (cloudDate == todayStr) {
               // Only sync if dates match, otherwise local will auto-reset anyway
               print("[AppProvider] Cloud Daily Usage for Today: $cloudUsage");
               await _storageService.setDailyScanCount(cloudUsage);
               // We don't overwrite local if it's higher? 
               // "Binding" usually implies max(local, cloud) or strict cloud?
               // Let's assume Cloud is truth. If user scanned on another device, cloud > local.
               // If local > cloud (offline usage?), we should technically update cloud?
               // For MVP simple binding: Take Cloud.
            }
         }
       } else {
         print("[AppProvider] User Logged Out -> Clearing Local Data (Privacy)");
         // 3. Clear Local Subscription & History
         await _storageService.clearSubscription();
         await _storageService.clearHistory();
         _history = [];
       }
       // Refresh State
       await _refreshMonetizationStatus();
    });
    
    // [FIX] Guest Sync Listener — stored so we can remove it on dispose.
    _guestListenerCallback = () async {
      if (_isDisposed) return;
      final isGuest = AuthService().isGuestNotifier.value;
      if (!isGuest) {
        // Guest Exited. If also not a cloud user, clear history.
        if (FirebaseAuth.instance.currentUser == null) {
           print("[AppProvider] Guest Mode Exited -> Clearing History");
           await _storageService.clearHistory();
           if (_isDisposed) return;
           _history = [];
           notifyListeners();
        }
      } else {
        // Guest Entered. Load history (should be empty/new)
        print("[AppProvider] Guest Mode Entered -> Loading History");
        _history = await _storageService.getHistory();
        if (_isDisposed) return;
        notifyListeners();
      }
      _refreshMonetizationStatus();
    };
    AuthService().isGuestNotifier.addListener(_guestListenerCallback!);
    
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _dayCheckTimer?.cancel();
    _authSubscription?.cancel();
    if (_guestListenerCallback != null) {
      AuthService().isGuestNotifier.removeListener(_guestListenerCallback!);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("[AppProvider] App Resumed -> Refreshing Monetization Status");
      _refreshMonetizationStatus();
      // If the cold-start Remote Config fetch failed (e.g. user was offline
      // at launch), try again on resume so settings like daily limit can
      // recover without forcing the user to relaunch.
      if (!ConfigService().hasFetchedConfig) {
        ConfigService().retryFetch();
      }
    }
  }

  void _startDayCheckTimer() {
    // Check every minute if the day has changed
    // In a real app, calculate time to midnight to save resources, but 1 min is fine
    _dayCheckTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
       // logic: _refreshMonetizationStatus() calls storage checks which resets if date changed
       // We can optimize by only calling if hour is 0? 
       // But user might change time zones. 
       // StorageService check logic is cheap (string comparison).
       _refreshMonetizationStatus();
    });
  }

  Future<void> _refreshMonetizationStatus() async {
    final wasPro = _isPro; // Previous state
    final previousType = _subscriptionType;
    
    _isPro = await _storageService.isProUser();
    _proExpirationDate = await _storageService.getProExpiration();
    _subscriptionType = await _storageService.getSubscriptionType(); // [NEW]
    AnalyticsService().setProStatus(isPro: _isPro, subscriptionType: _subscriptionType);

    // Check for expiration transition (Was Pro -> Now Not Pro)
    if (wasPro && !_isPro) {
      const noAlertTypes = {'monthly', 'annual', 'lifetime'};
      if (!noAlertTypes.contains(previousType) && !noAlertTypes.contains(_subscriptionType)) {
        _showExpirationAlert = true;
      }
    }

    // Stale subscription type kept showing as 'annual' months after the
    // subscription expired, which downstream code (paywall copy, expiration
    // alert filter above) misreads as "still subscribed to annual". Once
    // expired, the type field has no useful meaning — clear it.
    if (!_isPro && _subscriptionType != null) {
      _subscriptionType = null;
      await _storageService.clearSubscription();
    }
    
    // Check if it's a new day to reset daily usage
    // Logic: In real app, store "lastResetDate". For now, rely on StorageService logic or check here.
    // StorageService.getDailyScanCount() usually just returns int. 
    // We should ensure StorageService resets it.
    // Assuming StorageService handles "new day" logic internally when getting/setting.
    _dailyUsage = await _storageService.getDailyScanCount();
    _scanCredits = await _storageService.getWalletPoints();

    // Trial status: only meaningful for signed-in (non-guest) free users.
    // Guests are excluded to prevent reinstall-abuse of the trial window.
    final trialDays = ConfigService().trialDays;
    final isGuest = AuthService().isGuestNotifier.value;
    final isAuthed = FirebaseAuth.instance.currentUser != null && !isGuest;
    _isInTrial = isAuthed && !_isPro && await _storageService.isInTrialPeriod(trialDays);
    _trialDaysRemaining = await _storageService.trialDaysRemaining(trialDays);

    if (_isDisposed) return;
    notifyListeners();
  }

  /// Called after the user watches a rewarded ad to claim 1 bonus scan.
  Future<void> grantBonusScanFromAd() async {
    await _storageService.addWalletPoints(1);
    await _refreshMonetizationStatus();
  }
  
  void dismissExpirationAlert() {
    _showExpirationAlert = false;
    notifyListeners();
  }

  // Explicit alias for logic clarity
  Future<void> checkSubscriptionStatus() => _refreshMonetizationStatus();
  
  // Call this after a successful purchase
  Future<void> refreshProStatus() async {
    _errorMessage = null; // Fix: Clear error loop
    await _refreshMonetizationStatus();
  }
  
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // --- Navigation & UI Control ---
  void navigateTo(AppState state) {
    print("[AppProvider] Navigating to: $state");
    _currentScreen = state;
    _errorMessage = null; 
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    String saveValue = 'system';
    if (mode == ThemeMode.dark) saveValue = 'dark';
    else if (mode == ThemeMode.light) saveValue = 'light';
    
    _storageService.saveThemeMode(saveValue);
    notifyListeners();
  }

  void clearHistory() {
    print("[AppProvider] Clearing history");
    _history = [];
    _storageService.clearHistory();
    notifyListeners();
  }

  void resetToHome() {
    _currentMenuItems = [];
    _currentImageBytes = [];
    _currentImagePaths = [];
    _currentScanId = null;
    _errorMessage = null;
    _budget = null;
    _restaurantName = null;
    _sessionNotes = null;
    navigateTo(AppState.home);
  }

  // --- Currency Methods ---

  Future<void> _refreshRates() async {
    try {
        final rates = await _currencyService.fetchRates('usd'); 
        _exchangeRates = rates;
        _storageService.saveExchangeRates(rates);
        notifyListeners();
    } catch (e) {
        print("Failed to refresh rates: $e");
    }
  }
  
  void setTargetCurrency(String currency) {
      _targetCurrency = currency;
      _storageService.saveTargetCurrency(currency);
      AnalyticsService().logCurrencyChanged(currency: currency);
      notifyListeners();
  }
  
  double convertPrice(double price, String originalCurrency) {
      if (_exchangeRates.isEmpty) return price;
      if (originalCurrency == _targetCurrency) return price;
      
      final fromRate = _exchangeRates[originalCurrency.toUpperCase()] ?? 1.0; 
      final toRate = _exchangeRates[_targetCurrency.toUpperCase()] ?? 1.0;   
      
      return (price / fromRate) * toRate;
  }


  // --- Core Methods ---

  Future<void> processImages(List<XFile> imageFiles) async {
    print("[AppTrace] Action: Start processImages (${imageFiles.length} files)");

    // Re-entrancy guard. If the user taps "Process" twice in quick succession
    // (or two different UI surfaces both fire the call), without this guard
    // both calls pass the quota check, both navigate to processing, and the
    // user gets charged twice for the same scan.
    if (_isProcessing) {
      print("[AppTrace] processImages re-entrancy blocked.");
      return;
    }

    // Free the previous run's compressed bytes before we accumulate the
    // next batch. Without this, repeatedly scanning without finalising the
    // order keeps every Uint8List alive in memory.
    _currentImageBytes = [];

    // --- 1. Quota Check ---
    await _refreshMonetizationStatus();
    bool canProceed = false;

    bool usingCredits = false;

    if (_isPro) {
      print("[AppTrace] User is PRO. Proceeding.");
      canProceed = true;
    } else if (_isInTrial) {
      print("[AppTrace] User in trial period ($_trialDaysRemaining days left). Proceeding.");
      canProceed = true;
    } else if (_dailyUsage < dailyLimit) {
      print("[AppTrace] Using Free Quota: $_dailyUsage / $dailyLimit");
      canProceed = true;
    } else if (_scanCredits > 0) {
      print("[AppTrace] Using Scan Credit. Remaining: $_scanCredits");
      canProceed = true;
      usingCredits = true;
    } else {
      print("[AppTrace] Daily Quota Exceeded.");
      AnalyticsService().logQuotaExceeded();
      _errorMessage = "QUOTA_EXCEEDED";
      notifyListeners();
      return;
    }

    if (!canProceed) return;
    
    // --- 2. 先進入 Processing 頁面，廣告在 ProcessingScreen 啟動時並行觸發 ---
    print("[AppTrace] ${_isPro ? 'Pro User -> No Ad' : 'Free User -> Ad will show in ProcessingScreen'}");

    // 📊 埋點：开始掃描
    AnalyticsService().logMenuScanStarted(imageCount: imageFiles.length);
    final _scanStartTime = DateTime.now(); // 記錄開始時間，給 completed 用

    _isProcessing = true;
    _isViewingHistory = false; 
    _errorMessage = null;
    navigateTo(AppState.processing); 

    try {
      final List<Uint8List> allBytes = [];
      for (var file in imageFiles) {
        print("[AppTrace] Reading file ${file.path}...");
        final rawBytes = await file.readAsBytes();
        
        final rawSize = rawBytes.length;
        print("[AppTrace] Compressing...");
        final compressedBytes = await FlutterImageCompress.compressWithList(
          rawBytes,
          minHeight: 1600, // Slightly reduced
          minWidth: 1600,
          quality: 80,
        );
        allBytes.add(compressedBytes);
      }
      _currentImageBytes = allBytes;

      final targetLanguage = _getReadableLanguage();
      print("[AppTrace] Target Language for AI: $targetLanguage");

      // AI Analysis
      final results = await _geminiService.processMenuImages(allBytes, targetLanguage: targetLanguage);
      
      _currentMenuItems = results;
      
      if (_currentMenuItems.isEmpty) {
        throw Exception("NOT_A_MENU");
      }
      
      // Update Quota AFTER success if free user (skip during trial — they're unlimited)
      if (!_isPro && !_isInTrial) {
         if (usingCredits) {
           await _storageService.consumeWalletPoint();
         } else {
           await _storageService.incrementDailyScanCount();
         }
         await _refreshMonetizationStatus();
         
         // [NEW] Sync Usage to Cloud
         final user = FirebaseAuth.instance.currentUser;
         // Only sync if logged in and NOT guest
         if (user != null && !AuthService().isGuestNotifier.value) {
            final currentUsage = await _storageService.getDailyScanCount();
            final todayStr = DateTime.now().toIso8601String().split('T')[0];
            await DatabaseService().updateUserDailyUsage(user.uid, currentUsage, todayStr);
         }
      }
      
      print("[AppTrace] Analysis Success: ${_currentMenuItems.length} items found");

      // 📊 埋點：掃描成功
      final durationMs = DateTime.now().difference(_scanStartTime).inMilliseconds;
      AnalyticsService().logMenuScanCompleted(
        itemCount: _currentMenuItems.length,
        durationMs: durationMs,
      );

      // --- 3. Cloud Sync (Async) ---
      // We don't await this to keep UI fast. We fire and forget (or handle error silently)
      if (imageFiles.isNotEmpty && !AuthService().isGuestNotifier.value) {
         // Only save the first image for now to save storage, or handle multi-upload later
         final firstImageFile = File(imageFiles.first.path);
         // The raw text isn't directly exposed by GeminiService currently (it returns List<MenuItem>).
         // For now, we serialize the menu items back to JSON-like string or just ignore raw text if not needed.
         // Or better, we just save the processed items.
         
         // Assuming we want to save what we have.
         final modelUsed = await _geminiService.getConfiguredModel(); // Helper we added or just use ConfigService direct

         DatabaseService().saveScanRecord(
            imageFile: firstImageFile,
            aiResultText: "Processed Items Count: ${_currentMenuItems.length}", 
            modelUsed: modelUsed, 
            menuItems: _currentMenuItems.map((item) => item.toJson()).toList(),
         ).then((docId) {
            print("[Cloud] Backup success, ID: $docId");
            _currentScanId = docId; // [NEW] Save ID for later
         }); 
      } else if (AuthService().isGuestNotifier.value) {
         print("[AppTrace] Guest Mode: Skipping Cloud Backup");
      }

      navigateTo(AppState.ordering);

    } catch (e, stack) {
      print("[AppTrace] CRITICAL ERROR: $e");
      print("[AppTrace] Stack: $stack");
      // 📊 埋點：掃描失敗
      AnalyticsService().logMenuScanFailed(errorType: e.toString().split(':').first);
      _errorMessage = e.toString();
      // Route back home via the official navigator so listeners actually
      // rebuild — assigning _currentScreen directly skips notifyListeners
      // and leaves the UI on the processing screen until something else
      // happens to rebuild it.
      _currentScreen = AppState.home;
    } finally {
      print("[AppTrace] processImages Finally block.");
      _isProcessing = false;
      // Drop the working byte buffer on error/cancel paths too — we never
      // need it again once we leave the processing flow.
      if (_currentMenuItems.isEmpty) {
        _currentImageBytes = [];
      }
      notifyListeners();
    }
  }

  Future<void> finalizeOrder() async {
    print("[AppProvider] Finalizing Order...");
    if (cart.isEmpty) return;

    // 1. Save Images Locally for History
    List<String> savedPaths = [];
    if (_currentImageBytes.isNotEmpty) {
      savedPaths = await _storageService.saveImages(_currentImageBytes);
      _currentImagePaths = savedPaths; 
    } else {
       savedPaths = _currentImagePaths;
    }

    final newRecord = OrderRecord(
      id: const Uuid().v4(),
      timestamp: DateTime.now().millisecondsSinceEpoch,
      items: List.from(_currentMenuItems),
      totalAmount: totalAmount,
      currency: currency,
      imagePaths: savedPaths,
      restaurantName: _restaurantName,
      notes: _sessionNotes,
    );

    _history.insert(0, newRecord); // Add to top
    await _storageService.addOrder(newRecord);
    
    // [NEW] 階段二：Update Cloud Record
    if (_currentScanId != null && !AuthService().isGuestNotifier.value) {
       print("[AppProvider] Updating Cloud Record: $_currentScanId");
       try {
         // Create selected items list 
         List<Map<String, dynamic>> selectedItemsJson = cart.map((item) {
            return {
              'id': item.id,
              'originalName': item.originalName,
              'translatedName': item.translatedName,
              'price': item.price,
              'quantity': item.quantity,
              'category': item.category,
            };
         }).toList();

         await DatabaseService().updateOrderRecord(
           docId: _currentScanId!,
           selectedItems: selectedItemsJson,
           totalPrice: totalAmount,
           currency: currency
         );
       } catch (e) {
         print("[AppProvider] Failed to update cloud record: $e");
       }
    }

    resetToHome();
  }
  
  void selectOrder(OrderRecord record) {
     loadOrder(record);
  }

  void updateQuantity(String itemId, int delta) {
    print("[AppProvider] Update Quantity: $itemId, delta: $delta");
    final index = _currentMenuItems.indexWhere((item) => item.id == itemId);
    if (index != -1) {
      final item = _currentMenuItems[index];
      final newQuantity = item.quantity + delta;
      if (newQuantity >= 0) {
        _currentMenuItems[index].quantity = newQuantity;
        notifyListeners();
      }
    }
  }

  void updateMenuItem(MenuItem updatedItem) {
    print("[AppProvider] Updating Item: ${updatedItem.id}");
    final index = _currentMenuItems.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      _currentMenuItems[index] = updatedItem;
      notifyListeners();
    }
  }

  void removeMenuItem(String id) {
    print("[AppProvider] Removing Item: $id");
    _currentMenuItems.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void loadOrder(OrderRecord record) {
     print("[AppProvider] Loading Order: ${record.id}");
     _currentMenuItems = record.items.map((i) => MenuItem(
       id: i.id,
       category: i.category,
       originalName: i.originalName,
       translatedName: i.translatedName,
       price: i.price,
       currency: i.currency,
       quantity: i.quantity
     )).toList();

     // Handle Image (Prioritize Base64, then Local Path)
     if (record.imageBase64 != null) {
        try {
          _currentImageBytes = [base64Decode(record.imageBase64!)];
          _currentImagePaths = []; // No local path
        } catch (e) {
          print("Error decoding base64 image: $e");
          _currentImageBytes = [];
        }
     } else {
        _currentImagePaths = record.imagePaths;
        _currentImageBytes = []; 
     }

     _isViewingHistory = true;
     
     navigateTo(AppState.review);
  }

  String _getReadableLanguage([Locale? locale]) {
    final targetLocale = locale ?? PlatformDispatcher.instance.locale;
    
    final code = targetLocale.languageCode.toLowerCase();
    final script = targetLocale.scriptCode?.toLowerCase();
    final country = targetLocale.countryCode?.toLowerCase();

    if (code == 'zh') {
      if (script == 'hant' || country == 'tw' || country == 'hk') {
        return 'Traditional Chinese (繁體中文)';
      } else {
        return 'Simplified Chinese (简体中文)';
      }
    } else if (code == 'ja') {
      return 'Japanese (日本語)';
    } 
    return 'English (English)';
  }

  // --- TTS ---
  final TtsService _ttsService = TtsService();

  Future<void> playTts(MenuItem item) async {
    print("[AppProvider] TTS for: ${item.originalName} (${item.currency})");
    
    // 1. Infer Language from Currency
    String lang = 'en-US'; // Default
    if (item.currency == 'JPY') lang = 'ja-JP';
    else if (item.currency == 'KRW') lang = 'ko-KR';
    else if (item.currency == 'THB') lang = 'th-TH';
    else if (item.currency == 'CNY') lang = 'zh-CN';
    else if (item.currency == 'TWD') lang = 'zh-TW';
    else if (item.currency == 'EUR') lang = 'en-GB'; 
    else if (item.currency == 'USD') lang = 'en-US';

    print("[AppProvider] Infer language: $lang");

    AnalyticsService().logVoicePlaybackUsed();
    await _ttsService.speak(item.originalName, lang);
  }
  
  // --- Debug Methods ---
  Future<void> debugSetPro(int days, {String type = 'daily'}) async {
    final now = DateTime.now();
    // Use minutes: 5 to ensure it's "future" enough if days=0 or small test.
    final expiry = now.add(Duration(days: days, minutes: 5));
    await _storageService.setProExpiration(expiry);
    await _storageService.saveSubscriptionType(type);
    await refreshProStatus();
  }
  
  Future<void> debugExpirePro({String type = 'daily'}) async {
    // Set to yesterday
    final expiry = DateTime.now().subtract(const Duration(days: 1));
    await _storageService.setProExpiration(expiry);
    await _storageService.saveSubscriptionType(type);
    await refreshProStatus();
  }

  // Usage: debugResetMonetization(resetUsage: true) -> Free + Usage 0
  // Usage: debugResetMonetization(resetUsage: false) -> Free + Keep Usage
  Future<void> debugResetMonetization({bool resetUsage = true}) async {
    // We can't use _storageService.debugResetMonetization directly if we want granular control?
    // Let's just do it manually here to utilize the new setter.
    // Or call storage service clean + set usage.
    await _storageService.clearSubscription();
    if (resetUsage) {
       await _storageService.setDailyScanCount(0);
    }
    await refreshProStatus();
  }
  
  Future<void> debugSetDailyUsage(int count) async {
    await _storageService.setDailyScanCount(count);
    await refreshProStatus();
  }
  
  Future<void> debugIncrementStats() async {
    // Helper to test daily limit
    await _storageService.incrementDailyScanCount();
    await refreshProStatus();
  }

  String _detectCurrencyFromLocale() {
    final locale = PlatformDispatcher.instance.locale;
    final country = locale.countryCode?.toUpperCase();
    
    switch (country) {
      case 'TW': return 'TWD';
      case 'JP': return 'JPY';
      case 'KR': return 'KRW';
      case 'CN': return 'CNY';
      case 'HK': return 'HKD';
      case 'US': return 'USD';
      case 'GB': return 'GBP';
      case 'EU': 
      case 'DE':
      case 'FR':
      case 'IT':
      case 'ES':
        return 'EUR';
      default: return 'USD';
    }
  }
}
