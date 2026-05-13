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

  Future<void> initialize() async {
    await _remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(minutes: 1),
      // 開發時設為 0 (即時更新)，上線建議設為 3600 (1小時)
      minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 1),
    ));

    // 設定預設值 (避免 Firebase 連不上時 App 閃退)
    await _remoteConfig.setDefaults({
      'gemini_model': 'gemini-2.5-flash',
      'gemini_api_key': '',
      'gemini_api_keys_list': '[]',
      // ProxyCLI token（可從 Firebase 後台遠端設定，或 .env 本地備援）
      'proxycli_token': '',
      // 🛡️ 免費用戶每日掃描上限（可從 Firebase 後台遠端調整，不需更新 App）
      'free_daily_limit': 2,
      // 🎁 新用戶免費試用天數（從首次開啟 App 算起，期間內無限掃描）
      'trial_days': 7,
      // 🎬 Rewarded Ad（看影片換掃描額度）開關
      'rewarded_ad_enabled': true,
      // 🔔 全局廣告開關
      'ads_enabled': true,
      // 📣 首頁公告 — 各語言版本（空字串 = 不顯示）
      'announcement_text': '',    // 舊參數保留，作為繁體中文 fallback
      'announcement_zh': '',      // 繁體中文
      'announcement_en': '',      // 英文
      'announcement_ja': '',      // 日文
      'announcement_zh_hans': '', // 簡體中文
      // 🔄 強制更新的最低版本號（空字串 = 不強制）— 格式例如 "1.2.0"
      'force_update_version': '',
    });

    await _remoteConfig.fetchAndActivate();
    debugPrint("✅ Remote Config 更新完成");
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

  /// 🛡️ 免費用戶每日掃描次數上限（可從 Firebase 後台遠端調整）
  int get freeDailyLimit => _remoteConfig.getInt('free_daily_limit');

  /// 🎁 新用戶免費試用天數（首次開啟 App 後 N 天內無限掃描）
  int get trialDays => _remoteConfig.getInt('trial_days');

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
