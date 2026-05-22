
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/order_record.dart';

class StorageService {
  static const String _historyKey = 'cammenu_history';
  static const String _themeKey = 'cammenu_theme';
  
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'cammenu.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE orders (
            id TEXT PRIMARY KEY,
            timestamp INTEGER,
            totalAmount REAL,
            currency TEXT,
            imagePaths TEXT,
            items TEXT
          )
        ''');
      },
    );
  }

  /// Migrates data from SharedPreferences to SQLite if needed
  Future<void> migrateFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_historyKey);
    
    if (jsonString != null) {
      try {
        print("Migrating history from SharedPreferences to SQLite...");
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final List<OrderRecord> oldRecords = jsonList.map((e) => OrderRecord.fromJson(e)).toList();
        
        final db = await database;
        final batch = db.batch();
        
        for (var record in oldRecords) {
            // Check if exists
            final List<Map<String, dynamic>> maps = await db.query(
              'orders',
              where: 'id = ?',
              whereArgs: [record.id],
            );
            
            if (maps.isEmpty) {
               batch.insert(
                'orders',
                {
                  'id': record.id,
                  'timestamp': record.timestamp,
                  'totalAmount': record.totalAmount,
                  'currency': record.currency,
                  'imagePaths': jsonEncode(record.imagePaths),
                  'items': jsonEncode(record.items.map((e) => e.toJson()).toList()),
                },
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
        }
        
        await batch.commit(noResult: true);
        
        // Clear old prefs to avoid re-migration
        await prefs.remove(_historyKey);
        print("Migration complete.");
        
      } catch (e) {
        print('Error migrating history: $e');
      }
    }
  }

  // Old method signature kept for compatibility, but now iterates inserts (inefficient but safe refactor)
  // Better to use addOrder in AppProvider
  Future<void> saveHistory(List<OrderRecord> history) async {
     // This method implies "overwrite all history". 
     // For SQLite, we shouldn't delete everything and re-insert.
     // However, `saveHistory` in current AppProvider is called only when adding ONE item?
     // No, `_history.insert` and then `saveHistory`.
     // I will leave this as a "Save All" but it's bad practice for DB.
     // Instead, I will encourage using addOrder.
     
     // For now, loop insert to be safe.
     final db = await database;
     final batch = db.batch();
     for (var record in history) {
        batch.insert(
          'orders',
          {
            'id': record.id,
            'timestamp': record.timestamp,
            'totalAmount': record.totalAmount,
            'currency': record.currency,
            'imagePaths': jsonEncode(record.imagePaths),
            'items': jsonEncode(record.items.map((e) => e.toJson()).toList()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
     }
     await batch.commit(noResult: true);
  }
  
  Future<void> addOrder(OrderRecord record) async {
    final db = await database;
    await db.insert(
      'orders',
      {
        'id': record.id,
        'timestamp': record.timestamp,
        'totalAmount': record.totalAmount,
        'currency': record.currency,
        'imagePaths': jsonEncode(record.imagePaths),
        'items': jsonEncode(record.items.map((e) => e.toJson()).toList()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<OrderRecord>> getHistory() async {
    // Check for migration first
    await migrateFromPrefs();
  
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('orders', orderBy: 'timestamp DESC');

    return List.generate(maps.length, (i) {
      final map = maps[i];
      
      // Parse JSON fields
      final List<dynamic> itemsJson = jsonDecode(map['items'] as String);
      final List<dynamic> imagesJson = jsonDecode(map['imagePaths'] as String);
      
      // Reconstruct manually since OrderRecord.fromJson expects pure map structure matching its defined keys
      // Our DB columns are flat, but OrderRecord.fromJson expects 'items' as List.
      // We can construct a Map that OrderRecord.fromJson accepts.
      
      final Map<String, dynamic> reconstructMap = {
         'id': map['id'],
         'timestamp': map['timestamp'],
         'totalAmount': map['totalAmount'],
         'currency': map['currency'],
         'imagePaths': imagesJson,
         'items': itemsJson
      };

      return OrderRecord.fromJson(reconstructMap);
    });
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('orders');
    
    // Also clear prefs just in case
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
  }

  Future<String?> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey);
  }

  /// Save an image to the local filesystem and return the **filename** (not
  /// the absolute path). iOS sandbox paths embed a UUID that changes on
  /// reinstall / OS upgrade, so storing absolute paths breaks every history
  /// thumbnail. Always store filenames and resolve via [resolveImagePath].
  Future<String> saveImage(Uint8List imageBytes) async {
    final directory = await getApplicationDocumentsDirectory();
    final imageDirectory = Directory('${directory.path}/menu_images');

    if (!await imageDirectory.exists()) {
      await imageDirectory.create(recursive: true);
    }

    final String fileName = 'order_${DateTime.now().millisecondsSinceEpoch}_${imageDirectory.listSync().length}.jpg';
    final String filePath = '${imageDirectory.path}/$fileName';
    final File file = File(filePath);

    await file.writeAsBytes(imageBytes);
    return fileName;
  }

  Future<List<String>> saveImages(List<Uint8List> images) async {
    List<String> paths = [];
    for (var image in images) {
      final path = await saveImage(image);
      paths.add(path);
    }
    return paths;
  }

  /// Resolves a stored image reference into an absolute path valid for the
  /// current process. Accepts both the new filename-only format and legacy
  /// absolute paths (which we strip to basename before reattaching the
  /// current sandbox prefix, so old history written before the iOS sandbox
  /// path changed still resolves).
  Future<String> resolveImagePath(String stored) async {
    final directory = await getApplicationDocumentsDirectory();
    final imageDir = '${directory.path}/menu_images';
    if (stored.startsWith('/')) {
      final basename = stored.split('/').last;
      return '$imageDir/$basename';
    }
    return '$imageDir/$stored';
  }

  /// Sync variant used inside widget build. Caches the docs dir on first
  /// use; safe because the sandbox prefix is stable within a single process
  /// lifetime even though it changes between launches.
  static String? _cachedDocsDir;
  String resolveImagePathSync(String stored) {
    final cached = _cachedDocsDir;
    if (cached == null) return stored;
    final imageDir = '$cached/menu_images';
    if (stored.startsWith('/')) {
      final basename = stored.split('/').last;
      return '$imageDir/$basename';
    }
    return '$imageDir/$stored';
  }

  /// Must be called once at app startup before any UI tries to resolve
  /// image paths synchronously.
  Future<void> primeImagePathCache() async {
    final directory = await getApplicationDocumentsDirectory();
    _cachedDocsDir = directory.path;
  }

  Future<void> saveLocale(String localeCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cammenu_locale', localeCode);
  }

  Future<String?> getLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('cammenu_locale');
  }

  Future<void> saveTargetCurrency(String currencyCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cammenu_target_currency', currencyCode);
  }

  Future<String?> getTargetCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('cammenu_target_currency');
  }

  Future<void> saveExchangeRates(Map<String, double> rates) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(rates);
    await prefs.setString('cammenu_exchange_rates', jsonString);
  }

  Future<Map<String, double>?> getExchangeRates() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString('cammenu_exchange_rates');
    if (jsonString == null) return null;

    try {
      final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      // Convert Map<String, dynamic> to Map<String, double>
      return jsonMap.map((key, value) => MapEntry(key, (value as num).toDouble()));
    } catch (e) {
      print('Error parsing exchange rates: $e');
      return null;
    }
  }

  // --- Pro Status (Local Expiry) ---
  static const String _proExpirationKey = 'cammenu_pro_expiry';

  Future<void> setProExpiration(DateTime expirationDate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_proExpirationKey, expirationDate.millisecondsSinceEpoch);
  }
  
  Future<bool> isProUser() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMs = prefs.getInt(_proExpirationKey);
    if (expiryMs == null) return false;
    
    final expiry = DateTime.fromMillisecondsSinceEpoch(expiryMs);
    final now = DateTime.now();
    return now.isBefore(expiry);
  }

  Future<DateTime?> getProExpiration() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMs = prefs.getInt(_proExpirationKey);
    if (expiryMs == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(expiryMs);
  }

  // --- Subscription Type ---
  static const String _subTypeKey = 'cammenu_sub_type';

  Future<void> saveSubscriptionType(String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_subTypeKey, type);
  }

  Future<String?> getSubscriptionType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_subTypeKey);
  }

  Future<void> clearSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_proExpirationKey);
    await prefs.remove(_subTypeKey);
  }

  // --- Quota & Points ---

  static const String _dailyScanCountKey = 'daily_scan_count';
  static const String _lastScanDateKey = 'last_scan_date';
  static const String _walletPointsKey = 'wallet_points';
  static const String _firstInstallDateKey = 'first_install_date';

  /// Returns the user's first-install datetime; lazily sets it to now on first call.
  Future<DateTime> getOrSetFirstInstallDate() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(_firstInstallDateKey);
    if (stored != null) {
      return DateTime.fromMillisecondsSinceEpoch(stored);
    }
    final now = DateTime.now();
    await prefs.setInt(_firstInstallDateKey, now.millisecondsSinceEpoch);
    return now;
  }

  Future<void> setFirstInstallDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_firstInstallDateKey, date.millisecondsSinceEpoch);
  }

  /// True if the user is still within their `trialDays`-day trial window.
  Future<bool> isInTrialPeriod(int trialDays) async {
    if (trialDays <= 0) return false;
    final installed = await getOrSetFirstInstallDate();
    final elapsed = DateTime.now().difference(installed).inDays;
    return elapsed < trialDays;
  }

  /// Days remaining in trial. Negative if expired.
  Future<int> trialDaysRemaining(int trialDays) async {
    final installed = await getOrSetFirstInstallDate();
    final elapsed = DateTime.now().difference(installed).inDays;
    return trialDays - elapsed;
  }

  Future<void> checkAndResetDailyQuota() async {
    final prefs = await SharedPreferences.getInstance();
    final String? lastDateStr = prefs.getString(_lastScanDateKey);
    final String todayStr = DateTime.now().toIso8601String().split('T')[0];

    if (lastDateStr != todayStr) {
      // New day, reset count
      await prefs.setInt(_dailyScanCountKey, 0);
      await prefs.setString(_lastScanDateKey, todayStr);
    }
  }

  Future<int> getDailyScanCount() async {
    await checkAndResetDailyQuota();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_dailyScanCountKey) ?? 0;
  }

  Future<void> incrementDailyScanCount() async {
    final prefs = await SharedPreferences.getInstance();
    final int current = await getDailyScanCount(); // Ensures reset if needed
    await prefs.setInt(_dailyScanCountKey, current + 1);
  }

  Future<int> getWalletPoints() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_walletPointsKey) ?? 0;
  }

  Future<void> addWalletPoints(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final int current = prefs.getInt(_walletPointsKey) ?? 0;
    await prefs.setInt(_walletPointsKey, current + amount);
  }

  Future<void> setWalletPoints(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_walletPointsKey, amount);
  }

  Future<bool> consumeWalletPoint() async {
    final prefs = await SharedPreferences.getInstance();
    final int current = prefs.getInt(_walletPointsKey) ?? 0;
    if (current > 0) {
      await prefs.setInt(_walletPointsKey, current - 1);
      return true;
    }
    return false;
  }

  // Debug Helper
  Future<void> debugResetMonetization() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_proExpirationKey);
    await prefs.remove(_walletPointsKey);
    await prefs.remove(_dailyScanCountKey);
    await prefs.remove(_lastScanDateKey);
    await prefs.remove(_onboardingKey); // Also reset onboarding for testing
    await prefs.remove(_historyKey); // Optional: clear history too? Maybe not.
  }
  Future<void> setDailyScanCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dailyScanCountKey, count);
  }

  // --- Onboarding ---
  static const String _onboardingKey = 'has_seen_onboarding';

  Future<void> setHasSeenOnboarding(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, seen);
  }

  Future<bool> getHasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }
  // --- Guest Mode (Visitor) ---
  static const String _guestModeKey = 'cammenu_is_guest';
  static const String _guestNameKey = 'cammenu_guest_name';
  static const String _guestAvatarKey = 'cammenu_guest_avatar';

  Future<void> setGuestMode(bool isGuest) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestModeKey, isGuest);
  }

  Future<bool> isGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_guestModeKey) ?? false;
  }

  Future<void> setGuestProfile({required String name, String? avatarPath}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_guestNameKey, name);
    if (avatarPath != null) {
      await prefs.setString(_guestAvatarKey, avatarPath);
    } else {
      await prefs.remove(_guestAvatarKey);
    }
  }

  Future<Map<String, String?>> getGuestProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString(_guestNameKey),
      'avatar': prefs.getString(_guestAvatarKey),
    };
  }
  
  Future<void> clearGuestData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_guestModeKey);
    await prefs.remove(_guestNameKey);
    await prefs.remove(_guestAvatarKey);
    // Note: We do NOT clear history/usage here by default, 
    // unless explicit "Reset" is called. 
    // But if we want to ensure next guest starts fresh? 
    // The requirement says "Visitor data saved locally". 
    // If user "Exits Guest Mode", logic suggests clearing or keeping?
    // User said "Cannot recover if deleted". 
    // Usually "Logout" from guest implies wiping data or just leaving the mode.
    // For safety/privacy, usually we wipe guest data on logout.
    // I will add a method to wipe everything for guest cleanup if needed.
  }
  // --- In-App Review ---
  static const String _successCountKey = 'cammenu_success_count';

  Future<int> getSuccessCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_successCountKey) ?? 0;
  }

  Future<int> incrementSuccessCount() async {
    final prefs = await SharedPreferences.getInstance();
    final int current = prefs.getInt(_successCountKey) ?? 0;
    final int newVal = current + 1;
    await prefs.setInt(_successCountKey, newVal);
    return newVal;
  }
}
