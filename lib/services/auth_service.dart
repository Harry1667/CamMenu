import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'database_service.dart';
import 'storage_service.dart';

class AuthService {
  // Singleton Pattern
  static final AuthService _instance = AuthService._internal();
  
  factory AuthService() {
    return _instance;
  }
  
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  // DatabaseService creates its own instance, which is fine as it's stateless or handles its own state.
  final DatabaseService _dbService = DatabaseService();

  // 取得目前用戶
  User? get currentUser => _auth.currentUser;

  // 監聽登入狀態變化
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Google 登入
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null; // 用戶取消

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      // 🔥 關鍵步驟：告訴 Analytics 現在是誰在用
      if (user != null) {
        await _analytics.setUserId(id: user.uid);
        debugPrint("登入成功，User ID: ${user.uid}");
      }
      return user;
    } catch (e) {
      debugPrint("Google 登入失敗: $e");
      return null;
    }
  }

  // --- 2. Apple 登入 (僅限 iOS) ---
  Future<User?> signInWithApple() async {
    try {
      // 觸發 Apple 登入流程
      final AuthorizationCredentialAppleID appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // 生成 OAuth 憑證
      final OAuthProvider oAuthProvider = OAuthProvider('apple.com');
      final AuthCredential credential = oAuthProvider.credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      // 登入 Firebase
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      // 🔥 關鍵：綁定 Analytics User ID
      if (user != null) {
        await _analytics.setUserId(id: user.uid);
        debugPrint("✅ Apple 登入成功: ${user.uid}");
      }
      return user;
    } catch (e) {
      debugPrint("❌ Apple 登入失敗: $e");
      return null;
    }
  }

  // --- 3. 登出 ---
  Future<void> signOut() async {
    await _auth.signOut();
    try {
       await GoogleSignIn().signOut(); // 也要登出 Google 帳號
    } catch (_) {}
    
    // Guest Cleanup
    if (isGuestNotifier.value) {
       debugPrint("👋 Guest Logout: Clearing Guest Mode flag");
       await StorageService().setGuestMode(false);
       // Optional: Decide if we want to wipe data here. 
       // User requirement: "Local data stored, warning: cannot recover".
       // This implies if they logout/delete app, it's gone.
       // Let's strictly follow "Exit Guest Mode" = Logout.
       isGuestNotifier.value = false;
    }
    
    // 清除 Analytics 的 User ID (回歸匿名狀態)
    await _analytics.setUserId(id: null);
    debugPrint("👋 已登出");
  }

  // --- 4. 刪除帳號 (App Store Requirement) ---
  // 這會一併清除：Firestore 資料、Auth 帳號
  Future<void> deleteAccount() async {
    // [NEW] Guest Mode Deletion
    if (isGuestNotifier.value) {
       debugPrint("🗑️ Guest Deletion: Wiping local guest data...");
       // 1. Clear Guest local info
       await StorageService().clearGuestData(); 
       await StorageService().setHasSeenOnboarding(false); // Reset onboarding for clean slate
       // 2. Clear History (Handled by AppProvider listener or explicit clear)
       // Better to ensure it here too via StorageService just in case.
       await StorageService().clearHistory();
       
       // 3. Exit Guest Mode (triggers AppProvider listener)
       await signOut();
       debugPrint("✅ Guest Account Deleted");
       return;
    }

    try {
      final user = _auth.currentUser;
      if (user != null) {
        final uid = user.uid;
        
        // 1. 清除 Firestore 資料 (使用者所有雲端紀錄)
        debugPrint("⏳ 正在清除雲端資料...");
        
        // Reset Onboarding Flag so user sees intro if they register again
        await _dbService.deleteUserData(uid);
        await StorageService().setHasSeenOnboarding(false);
        
        // 2. 刪除 Auth 帳號 (加入 Re-auth 邏輯)
        debugPrint("⏳ 正在刪除 Auth 帳號...");
        try {
          await user.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login') {
            debugPrint("⚠️ 需要重新驗證，正在啟動重新登入流程...");
            
            bool isGoogle = user.providerData.any((info) => info.providerId == 'google.com');
            bool isApple = user.providerData.any((info) => info.providerId == 'apple.com');
            
            if (isGoogle) {
              await _reauthenticateWithGoogle();
            } else if (isApple) {
              await _reauthenticateWithApple();
            } else {
              debugPrint("❌ 不支援的登入方式或需手動重登");
              throw e;
            }
            
            // 重新驗證成功，再次嘗試刪除
            await user.delete();
            debugPrint("✅ 重新驗證後，帳號刪除成功");
          } else {
            rethrow;
          }
        }
        
        // 3. 確保本地登出與清理
        await signOut(); 
        
        debugPrint("✅ 帳號已徹底刪除 (Auth + Firestore)");
      }
    } catch (e) {
      debugPrint("❌ 刪除帳號失敗: $e");
      rethrow;
    }
  }

  /// Google 重新驗證輔助函式
  Future<void> _reauthenticateWithGoogle() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    try {
      debugPrint("🔄 啟動 Google 重新驗證...");
      // 強制彈出選擇帳號窗口
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(code: 'aborted-by-user', message: '用戶取消了重新驗證');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await user.reauthenticateWithCredential(credential);
      debugPrint("✅ Google 重新驗證成功");
    } catch (e) {
      debugPrint("❌ Google 重新驗證失敗: $e");
      rethrow;
    }
  }

  /// Apple 重新驗證輔助函式
  Future<void> _reauthenticateWithApple() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    try {
      debugPrint("🔄 啟動 Apple 重新驗證...");
      final AuthorizationCredentialAppleID appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email, 
          AppleIDAuthorizationScopes.fullName
        ],
      );

      final OAuthProvider oAuthProvider = OAuthProvider('apple.com');
      final AuthCredential credential = oAuthProvider.credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      await user.reauthenticateWithCredential(credential);
      debugPrint("✅ Apple 重新驗證成功");
    } catch (e) {
      debugPrint("❌ Apple 重新驗證失敗: $e");
      rethrow;
    }
  }

  // --- 5. Guest Mode (Visitor) ---
  final ValueNotifier<bool> isGuestNotifier = ValueNotifier<bool>(false);

  Future<void> signInAsGuest() async {
    debugPrint("🚪 Entering Guest Mode...");
    await StorageService().setGuestMode(true);
    
    // Set default guest profile if not exists
    final profile = await StorageService().getGuestProfile();
    if (profile['name'] == null) {
       await StorageService().setGuestProfile(name: "Guest Visitor");
    }

    isGuestNotifier.value = true;
    debugPrint("✅ Guest Mode Active");
  }

  Future<void> checkGuestStatus() async {
    final isGuest = await StorageService().isGuestMode();
    if (isGuest) {
      isGuestNotifier.value = true;
      debugPrint("ℹ️ User is in Guest Mode");
    }
  }
}
