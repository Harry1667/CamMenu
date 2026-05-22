import 'dart:io';
import 'dart:convert'; // 用來轉 Base64
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart'; // 剛剛安裝的壓縮套件

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 注意：我們移除了 FirebaseStorage 的變數，因為用不到了

  Future<String?> saveScanRecord({
    required File imageFile,
    required String aiResultText,
    required String modelUsed,
    List<dynamic>? menuItems,
  }) async {
    User? user = _auth.currentUser;
    if (user == null) {
      debugPrint("⚠️ 未登入用戶，跳過儲存");
      return null;
    }

    try {
      String uid = user.uid;
      
      debugPrint("🚀 正在壓縮圖片以符合 Firestore 限制...");

      // 1. 強力壓縮圖片 (目標：小於 1MB，建議 500KB 左右)
      // 我們把解析度限制在 800x800，品質降到 60%，這樣檔案會非常小
      Uint8List? compressedBytes = await FlutterImageCompress.compressWithFile(
        imageFile.absolute.path,
        minWidth: 800,
        minHeight: 800,
        quality: 60, 
      );

      if (compressedBytes == null) {
        throw Exception("圖片壓縮失敗");
      }

      // 2. 轉成 Base64 字串
      String base64Image = base64Encode(compressedBytes);
      debugPrint("✅ 圖片轉碼成功 (長度: ${base64Image.length})");

      // 3. 直接寫入 Firestore (注意：我們存的是 'image_base64' 而不是 'image_url')
      DocumentReference docRef = await _firestore
          .collection('users')
          .doc(uid)
          .collection('history')
          .add({
        'created_at': FieldValue.serverTimestamp(),
        'image_base64': base64Image,  // 🔥 關鍵改變：存字串
        'raw_ai_text': aiResultText,
        'menu_items': menuItems ?? [],
        'model_used': modelUsed,
        'is_favorite': false,
      });

      debugPrint("✅ Firestore 資料儲存成功！ID: ${docRef.id}");
      return docRef.id;

    } catch (e) {
      debugPrint("❌ 儲存失敗: $e");
      return null;
    }
  }

  /// [NEW] 階段二：更新訂單資訊
  /// 當用戶在購物車按下「確認/結帳」時呼叫此函式
  Future<void> updateOrderRecord({
    required String docId, // 這是 saveScanRecord 回傳的那個 ID
    required List<Map<String, dynamic>> selectedItems, // 用戶選中的菜 (quantity > 0)
    required double totalPrice,
    required String currency,
  }) async {
    User? user = _auth.currentUser;
    if (user == null) return;

    try {
      debugPrint("🚀 更新訂單紀錄: $docId, 項目數: ${selectedItems.length}");

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('history')
          .doc(docId)
          .update({ // 使用 update 只更新特定欄位，不會覆蓋圖片
        'selected_items': selectedItems, // 這是你真正吃的
        'total_price': totalPrice,
        'currency': currency,
        'has_ordered': true, // 標記為「有實際點餐」
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      debugPrint("✅ 訂單更新成功！");
    } catch (e) {
      debugPrint("❌ 更新訂單失敗: $e");
      // 這裡可以選擇不拋出錯誤，因為就算失敗，至少原始掃描還在
    }
  }

  /// 刪除歷史紀錄
  Future<void> deleteScanRecord(String uid, String docId) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('history')
          .doc(docId)
          .delete();
      debugPrint("✅ 紀錄已刪除: $docId");
    } catch (e) {
      debugPrint("❌ 刪除失敗: $e");
      throw e;
    }
  }

  /// 徹底刪除用戶所有雲端資料 (App Store privacy requirement).
  ///
  /// Two improvements over the naive per-doc loop:
  ///   1. Batched writes — 1000-doc histories used to be 1000 round trips;
  ///      now they go in batches of 400 (Firestore's batch ceiling is 500).
  ///   2. Verification pass — re-queries afterwards and retries leftovers
  ///      once, so a transient network blip doesn't silently leave records
  ///      behind (which would fail Apple's privacy audit on resubmission).
  Future<void> deleteUserData(String uid) async {
    debugPrint("🔥 開始刪除用戶雲端資料: $uid");
    try {
      await _deleteHistoryBatched(uid);

      // Verification: anything still here means the previous pass missed
      // it (Firestore added a doc concurrently, batch retried mid-network,
      // etc.). Retry once with the same batched approach.
      final leftovers = await _firestore
          .collection('users')
          .doc(uid)
          .collection('history')
          .limit(1)
          .get();
      if (leftovers.docs.isNotEmpty) {
        debugPrint("⚠️ Verification found leftovers, retrying delete pass");
        await _deleteHistoryBatched(uid);
      }

      await _firestore.collection('users').doc(uid).delete();
      debugPrint("✅ 雲端資料清除完畢");
    } catch (e) {
      debugPrint("❌ 刪除雲端資料失敗: $e");
      rethrow;
    }
  }

  Future<void> _deleteHistoryBatched(String uid) async {
    const int batchSize = 400;
    while (true) {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('history')
          .limit(batchSize)
          .get();
      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snapshot.docs.length < batchSize) break;
    }
  }

  // Pending migration: Base64 Avatar
  // 目前因為拿不到 URL，所以暫時無法更新 auth.photoURL
  Future<String?> updateUserAvatar(File imageFile) async {
      debugPrint("⚠️ (Base64 Mode) Avatar update momentarily disabled to save costs.");
      return null;
  }

  /// [NEW] 更新用戶訂閱狀態 (Sync Purchase to Cloud)
  Future<void> updateUserSubscription(String uid, {
    required bool isPro,
    required DateTime? expirationDate,
    required String? subscriptionType,
  }) async {
    try {
      debugPrint("☁️ Syncing Subscription to Cloud: Pro=$isPro, Exp=$expirationDate");
      await _firestore.collection('users').doc(uid).set({
        'is_pro': isPro,
        'pro_expiration': expirationDate, // Firestore handles DateTime
        'subscription_type': subscriptionType,
        'subscription_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)); // Merge so we don't wipe other user data
      debugPrint("✅ Subscription Cloud Sync Success");
    } catch (e) {
      debugPrint("❌ Subscription Cloud Sync Failed: $e");
      // Don't throw, just log. Local purchase is what matters most for UX immediately.
    }
  }

  /// [NEW] 獲取用戶訂閱狀態 (Restore from Cloud)
  Future<Map<String, dynamic>?> getUserSubscription(String uid) async {
    try {
      debugPrint("☁️ Fetching Subscription from Cloud...");
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        debugPrint("✅ Found Cloud Subscription Data");
        return {
          'is_pro': data['is_pro'] ?? false,
          'pro_expiration': (data['pro_expiration'] as Timestamp?)?.toDate(),
          'subscription_type': data['subscription_type'],
        };
      }
      return null;
    } catch (e) {
      debugPrint("❌ Fetch Subscription Failed: $e");
      return null;
    }
  }
  /// 取得 Firestore 記錄的首次安裝日期（防試用期被 reinstall 繞過）
  Future<DateTime?> getFirstInstallDate(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final ts = doc.data()!['first_install_date'];
        if (ts is Timestamp) return ts.toDate();
      }
      return null;
    } catch (e) {
      debugPrint("❌ getFirstInstallDate failed: $e");
      return null;
    }
  }

  /// 寫入首次安裝日期（僅首次；已存在時不覆蓋）
  Future<void> setFirstInstallDate(String uid, DateTime date) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data()?['first_install_date'] != null) return;
      await _firestore.collection('users').doc(uid).set({
        'first_install_date': date,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("❌ setFirstInstallDate failed: $e");
    }
  }

  /// [NEW] 更新用戶今日用量 (Sync Usage to Cloud)
  Future<void> updateUserDailyUsage(String uid, int usage, String date) async {
    try {
      debugPrint("☁️ Syncing Daily Usage: $usage (Date: $date)");
       await _firestore.collection('users').doc(uid).set({
        'daily_usage': usage,
        'last_usage_date': date,
        'usage_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("❌ Usage Sync Failed: $e");
    }
  }

  /// [NEW] 獲取用戶今日用量 (Restore from Cloud)
  Future<Map<String, dynamic>?> getUserDailyUsage(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        return {
          'daily_usage': data['daily_usage'] ?? 0,
          'last_usage_date': data['last_usage_date'],
        };
      }
      return null;
    } catch (e) {
       debugPrint("❌ Fetch Usage Failed: $e");
       return null;
    }
  }
}
