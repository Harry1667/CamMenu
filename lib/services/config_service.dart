import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'dart:math';

class ConfigService {
  static final ConfigService _instance = ConfigService._internal();
  factory ConfigService() => _instance;
  ConfigService._internal();

  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  bool _defaultsApplied = false;
  bool _fetchedAtLeastOnce = false;
  bool get hasFetchedConfig => _fetchedAtLeastOnce;

  Future<void> initialize() async {
    if (!_defaultsApplied) {
      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(minutes: 1),
        minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 1),
      ));

      // 設定預設值 (避免 Firebase 連不上時 App 閃退)
      await _remoteConfig.setDefaults({
        'gemini_model': 'gemini-2.5-flash',
        'gemini_api_key': '',
        'gemini_api_keys_list': '[]',
        'proxycli_token': '',
        'free_daily_limit': 2,
        'trial_days': 7,
        'rewarded_ad_enabled': true,
        'ads_enabled': true,
        'announcement_text': '',
        'announcement_zh': '',
        'announcement_en': '',
        'announcement_ja': '',
        'announcement_zh_hans': '',
        'force_update_version': '',
      });
      _defaultsApplied = true;
    }

    try {
      await _remoteConfig.fetchAndActivate();
      _fetchedAtLeastOnce = true;
      debugPrint("✅ Remote Config 更新完成");
    } catch (e) {
      // Defaults are still active even if the network fetch failed, so the
      // app stays usable. Callers (AppProvider lifecycle observer) retry
      // initialize() on resume so a flaky cold-start network doesn't lock
      // the user into the fallback limits all session long.
      debugPrint("⚠️ Remote Config fetch failed: $e");
    }
  }

  /// Retries the fetch (defaults already set). Safe to call from
  /// AppLifecycleState.resumed; cheap when the cache is fresh.
  Future<void> retryFetch() async {
    try {
      await _remoteConfig.fetchAndActivate();
      _fetchedAtLeastOnce = true;
    } catch (e) {
      debugPrint("⚠️ Remote Config retry failed: $e");
    }
  }

  /// ProxyCLI Bearer token — 優先用 Remote Config，fallback 到 .env
  String get proxycliToken {
    final fromRemote = _remoteConfig.getString('proxycli_token').trim();
    if (fromRemote.isNotEmpty) return fromRemote;
    return dotenv.env['PROXYCLI_TOKEN'] ?? '';
  }

  // 取得模型名稱
  String get geminiModel => _remoteConfig.getString('gemini_model');

  // 🔥 新增：專門給「文字翻譯」使用的模型
  String get geminiTextModel {
    final textModel = _remoteConfig.getString('gemini_text_model');
    return textModel.isNotEmpty ? textModel : geminiModel;
  }

  /// 🛡️ 免費用戶每日掃描次數上限（可從 Firebase 後台遠端調整）.
  /// Clamped defensively — a misconfigured 0 or negative value in the
  /// Firebase console would otherwise lock every free user out of scanning
  /// entirely (the "X < dailyLimit" gate never passes).
  int get freeDailyLimit {
    final raw = _remoteConfig.getInt('free_daily_limit');
    if (raw < 1) return 1;
    if (raw > 100) return 100;
    return raw;
  }

  /// 🎁 新用戶免費試用天數（首次開啟 App 後 N 天內無限掃描）
  int get trialDays {
    final raw = _remoteConfig.getInt('trial_days');
    if (raw < 0) return 0;
    if (raw > 365) return 365;
    return raw;
  }

  /// 🎬 Rewarded Ad 開關
  bool get rewardedAdEnabled => _remoteConfig.getBool('rewarded_ad_enabled');

  /// 🔔 全局廣告開關
  bool get adsEnabled => _remoteConfig.getBool('ads_enabled');

  /// 📣 根據語言回傳對應的公告文字
  /// 優先順序：語言對應 key → 英文 → announcement_text（舊參數）→ 空字串
  String getAnnouncementForLocale(String languageCode) {
    final keyMap = {
      'zh': 'announcement_zh',
      'en': 'announcement_en',
      'ja': 'announcement_ja',
    };

    // 簡體中文（zh_Hans）特殊處理
    final key = languageCode == 'zh' ? 'announcement_zh' : keyMap[languageCode];
    final localizedText = _remoteConfig.getString(key ?? 'announcement_en').trim();

    if (localizedText.isNotEmpty) return localizedText;

    // Fallback: 英文
    final enText = _remoteConfig.getString('announcement_en').trim();
    if (enText.isNotEmpty) return enText;

    // Fallback: 舊版 announcement_text
    return _remoteConfig.getString('announcement_text').trim();
  }

  /// 🔄 強制更新的最低版本號（空字串表示不強制）
  String get forceUpdateVersion => _remoteConfig.getString('force_update_version');

  // 🔥 重點修改：隨機取得一個 API Key
  String getRandomApiKey() {
    try {
      // 1. 從 Remote Config 拿到那串 JSON 字串
      String jsonString = _remoteConfig.getString('gemini_api_keys_list');
      
      // 2. 解析 JSON 變成 List
      List<dynamic> decodedList = jsonDecode(jsonString);
      
      // 3. 確保列表不是空的
      if (decodedList.isEmpty) {
        debugPrint("⚠️ Key 列表是空的！"); // 如果列表為空，嘗試回傳舊的單一 Key 作為備援，或者空字串
        return _remoteConfig.getString('gemini_api_key');
      }

      // 4. 隨機選一個索引 (0 ~ length-1)
      int randomIndex = Random().nextInt(decodedList.length);
      
      String selectedKey = decodedList[randomIndex];
      // debugPrint("🎲 隨機選中了第 ${randomIndex + 1} 個 Key");
      
      return selectedKey;

    } catch (e) {
      debugPrint("❌ 解析 Key 列表失敗: $e");
      // 萬一解析失敗，回傳原本的單一 Key 參數作為備援
      return _remoteConfig.getString('gemini_api_key');
    }
  }
}
