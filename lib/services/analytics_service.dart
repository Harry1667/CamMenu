import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// 📊 Analytics Service — 集中管理所有 Firebase Analytics 埋點
/// 所有事件名稱統一定義在這裡，避免 typo 和散亂
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// 取得當前用戶 UID（未登入時回傳 "anonymous"）
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';

  // ══════════════════════════════════════════════════════════
  // 🔍 核心 AI 分析流程
  // ══════════════════════════════════════════════════════════

  /// 用戶按下「分析菜單」按鈕
  Future<void> logMenuScanStarted({required int imageCount}) async {
    print('📊 [Analytics] menu_scan_started (images: $imageCount)');
    await _analytics.logEvent(
      name: 'menu_scan_started',
      parameters: {
        'user_id': _uid,
        'image_count': imageCount,
      },
    );
  }

  /// AI 分析成功，結果回傳
  Future<void> logMenuScanCompleted({
    required int itemCount,
    required int durationMs,
  }) async {
    print('📊 [Analytics] menu_scan_completed (items: $itemCount, ms: $durationMs)');
    await _analytics.logEvent(
      name: 'menu_scan_completed',
      parameters: {
        'user_id': _uid,
        'item_count': itemCount,
        'duration_ms': durationMs,
      },
    );
  }

  /// AI 分析失敗
  Future<void> logMenuScanFailed({required String errorType}) async {
    print('📊 [Analytics] menu_scan_failed (error: $errorType)');
    await _analytics.logEvent(
      name: 'menu_scan_failed',
      parameters: {
        'user_id': _uid,
        'error_type': errorType,
      },
    );
  }

  /// 免費用戶超過每日配額
  Future<void> logQuotaExceeded() async {
    print('📊 [Analytics] quota_exceeded');
    await _analytics.logEvent(
      name: 'quota_exceeded',
      parameters: {'user_id': _uid},
    );
  }

  // ══════════════════════════════════════════════════════════
  // 💰 付費轉換漏斗
  // ══════════════════════════════════════════════════════════

  /// Paywall 頁面被顯示
  /// [source]: 來源，例如 'quota_exceeded' / 'onboarding' / 'header_button'
  Future<void> logPaywallViewed({required String source}) async {
    print('📊 [Analytics] paywall_viewed (source: $source)');
    await _analytics.logEvent(
      name: 'paywall_viewed',
      parameters: {
        'user_id': _uid,
        'source': source,
      },
    );
  }

  /// 用戶點擊購買按鈕
  /// [planId]: 'daily' / 'weekly' / 'monthly'
  Future<void> logPurchaseTapped({required String planId}) async {
    print('📊 [Analytics] purchase_tapped (plan: $planId)');
    await _analytics.logEvent(
      name: 'purchase_tapped',
      parameters: {
        'user_id': _uid,
        'plan_id': planId,
      },
    );
  }

  /// 購買成功
  Future<void> logPurchaseSuccess({required String planId}) async {
    print('📊 [Analytics] purchase_success (plan: $planId)');
    await _analytics.logEvent(
      name: 'purchase_success',
      parameters: {
        'user_id': _uid,
        'plan_id': planId,
      },
    );
  }

  /// 購買失敗
  Future<void> logPurchaseFailed({required String planId, required String reason}) async {
    print('📊 [Analytics] purchase_failed (plan: $planId, reason: $reason)');
    await _analytics.logEvent(
      name: 'purchase_failed',
      parameters: {
        'user_id': _uid,
        'plan_id': planId,
        'reason': reason,
      },
    );
  }

  // ══════════════════════════════════════════════════════════
  // 📺 廣告
  // ══════════════════════════════════════════════════════════

  /// 廣告成功展示
  Future<void> logAdShown() async {
    print('📊 [Analytics] ad_shown');
    await _analytics.logEvent(
      name: 'ad_shown',
      parameters: {'user_id': _uid},
    );
  }

  // ══════════════════════════════════════════════════════════
  // 👤 用戶
  // ══════════════════════════════════════════════════════════

  /// 用戶登入成功
  /// [method]: 'google' / 'apple' / 'guest'
  Future<void> logUserLogin({required String method}) async {
    print('📊 [Analytics] user_login (method: $method)');
    await _analytics.logLogin(loginMethod: method);
  }

  // ══════════════════════════════════════════════════════
  // 📱 頁面追蹤（停留時間由 Firebase 自動計算）
  // ══════════════════════════════════════════════════════

  /// 📊 記錄當前頁面名稱— Firebase 會自動計算停留時間
  /// 建議在每個頁面的 initState() 裡呼叫
  Future<void> logScreen(String screenName) async {
    print('📊 [Analytics] Screen: $screenName');
    await _analytics.logScreenView(screenName: screenName);
  }

  // ══════════════════════════════════════════════════════════════════════
  // 💳 Paywall 漏斗補充
  // ══════════════════════════════════════════════════════════════════════

  Future<void> logPaywallClosed() async {
    print('📊 [Analytics] paywall_closed');
    await _analytics.logEvent(name: 'paywall_closed', parameters: {'user_id': _uid});
  }

  Future<void> logPaywallTabSwitched({required String tab}) async {
    print('📊 [Analytics] paywall_tab_switched (tab: $tab)');
    await _analytics.logEvent(
      name: 'paywall_tab_switched',
      parameters: {'user_id': _uid, 'tab': tab},
    );
  }

  Future<void> logRestoreSuccess() async {
    print('📊 [Analytics] restore_success');
    await _analytics.logEvent(name: 'restore_success', parameters: {'user_id': _uid});
  }

  Future<void> logRestoreFailed({required String reason}) async {
    print('📊 [Analytics] restore_failed (reason: $reason)');
    await _analytics.logEvent(
      name: 'restore_failed',
      parameters: {'user_id': _uid, 'reason': reason},
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // 🎓 Onboarding
  // ══════════════════════════════════════════════════════════════════════

  Future<void> logOnboardingCompleted() async {
    print('📊 [Analytics] onboarding_completed');
    await _analytics.logEvent(name: 'onboarding_completed', parameters: {'user_id': _uid});
  }

  Future<void> logOnboardingSkipped() async {
    print('📊 [Analytics] onboarding_skipped');
    await _analytics.logEvent(name: 'onboarding_skipped', parameters: {'user_id': _uid});
  }

  // ══════════════════════════════════════════════════════════════════════
  // 📷 功能使用
  // ══════════════════════════════════════════════════════════════════════

  /// [source]: 'camera' 或 'library'
  Future<void> logPhotoSource({required String source}) async {
    print('📊 [Analytics] photo_source (source: $source)');
    await _analytics.logEvent(
      name: 'photo_source',
      parameters: {'user_id': _uid, 'source': source},
    );
  }

  Future<void> logVoicePlaybackUsed() async {
    print('📊 [Analytics] voice_playback_used');
    await _analytics.logEvent(name: 'voice_playback_used', parameters: {'user_id': _uid});
  }

  Future<void> logCurrencyChanged({required String currency}) async {
    print('📊 [Analytics] currency_changed (currency: $currency)');
    await _analytics.logEvent(
      name: 'currency_changed',
      parameters: {'user_id': _uid, 'currency': currency},
    );
  }

  Future<void> logHistoryItemDeleted() async {
    print('📊 [Analytics] history_item_deleted');
    await _analytics.logEvent(name: 'history_item_deleted', parameters: {'user_id': _uid});
  }

  // ══════════════════════════════════════════════════════
  // 🌍 語言屬性（User Property）
  // ══════════════════════════════════════════════════════

  /// 🇨🇳 記錄 App 內設定的語言（跟裝置語言區分，可能有差異）
  /// 在語言設定變更時呼叫，並在 App 啟動時呼叫一次
  Future<void> setAppLanguage(String languageCode) async {
    print('🌍 [Analytics] app_language: $languageCode');
    // Firebase user property 限制 36 字元
    await _analytics.setUserProperty(
      name: 'app_language',
      value: languageCode.substring(0, languageCode.length.clamp(0, 36)),
    );
  }

  // ══════════════════════════════════════════════════════
  // 👤 User Properties（訂閱狀態）
  // ══════════════════════════════════════════════════════

  Future<void> setProStatus({required bool isPro, String? subscriptionType}) async {
    print('🌍 [Analytics] user_property: is_pro=$isPro sub=$subscriptionType');
    await _analytics.setUserProperty(name: 'is_pro', value: isPro ? 'true' : 'false');
    if (subscriptionType != null) {
      await _analytics.setUserProperty(name: 'subscription_type', value: subscriptionType);
    }
  }
}
