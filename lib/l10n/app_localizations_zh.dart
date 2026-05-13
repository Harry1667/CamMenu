// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '智能菜單翻譯';

  @override
  String get myOrders => '我的訂單';

  @override
  String get selectedPhotos => '已選照片';

  @override
  String get clearAll => '清除全部';

  @override
  String processPhotos(Object count) {
    return '翻譯 $count 張照片';
  }

  @override
  String get newOrder => '新訂單';

  @override
  String get noOrdersYet => '尚無訂單';

  @override
  String get tapToAddPhotos => '點擊 + 新增照片';

  @override
  String get settings => '設定';

  @override
  String get passExpiredTitle => '通行證已過期';

  @override
  String get passExpiredMessage => '您的通行證已到期。立即續訂以繼續使用高級功能。';

  @override
  String get renew => '立即續訂';

  @override
  String get darkMode => '深色模式';

  @override
  String get clearHistory => '清除歷史紀錄';

  @override
  String get clear => '清除';

  @override
  String get camera => '相機';

  @override
  String get gallery => '相簿 (多選)';

  @override
  String get addPhotos => '新增照片';

  @override
  String processingFailed(Object error) {
    return '處理失敗: $error';
  }

  @override
  String get dismiss => '關閉';

  @override
  String get analyzingMenu => '正在分析菜單...';

  @override
  String get analyzingDescription => 'AI 正在識別文字並翻譯成您所選的語言';

  @override
  String get orderingTitle => '點餐';

  @override
  String reviewOrder(Object count) {
    return '查看訂單 ($count)';
  }

  @override
  String get total => '總計';

  @override
  String get reviewTitle => '確認訂單';

  @override
  String get confirmShow => '確認並出示';

  @override
  String get waiterCount => '數量';

  @override
  String get waiterOriginal => '原文';

  @override
  String get waiterView => '服務員模式';

  @override
  String get showStaff => '請向服務員出示此畫面';

  @override
  String get doneClose => '完成 / 關閉';

  @override
  String get language => '語言';

  @override
  String get followSystem => '跟隨系統';

  @override
  String get targetCurrency => '將菜單貨幣轉換為';

  @override
  String get editItem => '編輯菜單';

  @override
  String get itemName => '品名 (翻譯)';

  @override
  String get originalName => '品名 (原文)';

  @override
  String get price => '價格';

  @override
  String get delete => '刪除';

  @override
  String get cancel => '取消';

  @override
  String get save => '儲存';

  @override
  String get lightMode => '淺色模式';

  @override
  String get orderDetails => '訂單詳情';

  @override
  String get backToHome => '返回首頁';

  @override
  String get errorComplexMenu => '菜單過於複雜，請嘗試分開拍攝。';

  @override
  String get paywallTitle => '旅遊通行證';

  @override
  String get paywallSubtitle => '走進任何餐廳，都點得到喜歡的菜';

  @override
  String get viewPrivileges => '查看會員權益';

  @override
  String get restorePurchases => '恢復購買';

  @override
  String get autoRenewable => '自動續訂，隨時取消';

  @override
  String get mostPopular => '最受歡迎';

  @override
  String get bestValue => '超值首選';

  @override
  String get boosterPack => '加速包';

  @override
  String extraScans(Object count) {
    return '$count 次額外掃描';
  }

  @override
  String get dailyScans => '每日掃描';

  @override
  String get unlimited => '無限';

  @override
  String get ads => '廣告';

  @override
  String get noAds => '無廣告';

  @override
  String get speed => '速度';

  @override
  String get standard => '標準';

  @override
  String get priority => '優先';

  @override
  String get features => '功能';

  @override
  String get basic => '基礎';

  @override
  String get allUnlocked => '全部解鎖';

  @override
  String get free => '免費';

  @override
  String get pass => '通行證';

  @override
  String get welcomePro => '歡迎使用旅遊通行證！✈️';

  @override
  String get restoreSent => '恢復請求已發送';

  @override
  String get pointsExhaustedTitle => '今日免費次數已用完';

  @override
  String get pointsExhaustedMessage => '您今天的免費掃描已用完。升級通行證即可無限暢用！';

  @override
  String get getImmediately => '立即升級';

  @override
  String get featureLocked => '功能已鎖定';

  @override
  String get unlockGlobalFeatures => '升級通行證解鎖語音與匯率功能！';

  @override
  String get unlock => '解鎖';

  @override
  String get whyUpgrade => '為什麼升級？';

  @override
  String get currencyConverter => '匯率換算';

  @override
  String get voicePronunciation => '語音朗讀';

  @override
  String get manageSubscription => '管理訂閱';

  @override
  String get signInGoogle => '使用 Google 登入';

  @override
  String get signInApple => '使用 Apple 登入';

  @override
  String get signOut => '登出';

  @override
  String get processingComplete => '處理完成';

  @override
  String get profile => '個人頁面';

  @override
  String get yourOrder => '您的點餐';

  @override
  String get undo => '復原';

  @override
  String get itemDeleted => '已刪除項目';

  @override
  String get deleteConfirm => '刪除此紀錄？';

  @override
  String get deleteIrreversible => '此動作無法復原。';

  @override
  String get deleteRecord => '刪除紀錄';

  @override
  String get scanLimitFree => '每日限 1 次';

  @override
  String get scanLimitPro => '無限次暢用';

  @override
  String get adSupported => '含廣告';

  @override
  String get noAdsDetailed => '完全無廣告';

  @override
  String get menuSaveFeature => '完整菜單保存';

  @override
  String get currencyFeature => '實時匯率換算';

  @override
  String get voiceFeature => 'AI 語音朗讀';

  @override
  String get lockedStatus => '未解鎖';

  @override
  String get unlockedStatus => '已解鎖';

  @override
  String get welcomeTitle => '歡迎使用 CamMenu';

  @override
  String get welcomeSlogan => '看不懂菜單？讓 AI 為你點餐。';

  @override
  String get termsDisclaimer => '登入即代表同意服務條款與隱私政策。';

  @override
  String get tutorialScanTitle => '隨拍即翻';

  @override
  String get tutorialScanDesc => '對準任何語言的菜單拍照，AI 瞬間識別。';

  @override
  String get tutorialTranslateTitle => '懂菜，更懂你';

  @override
  String get tutorialTranslateDesc => '不只是翻譯，還能告訴你食材與過敏原。';

  @override
  String get tutorialHistoryTitle => '智慧點餐紀錄';

  @override
  String get tutorialHistoryDesc => '自動計算總金額，並將你的美食足跡存入雲端。';

  @override
  String get paywallTitleOnboarding => '出國前，先準備好';

  @override
  String get paywallSubtitleOnboarding => '7 天免費試用 · 到期前可取消';

  @override
  String get startFreeTrial => '開始免費試用';

  @override
  String get freeTrialBadge => '7 天免費試用';

  @override
  String cancelAnytime(Object price) {
    return '之後每週 $price，隨時可取消。';
  }

  @override
  String get skip => '跳過';

  @override
  String get getStarted => '開始使用';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get termsOfUse => '使用條款';

  @override
  String get deleteAccount => '刪除帳號';

  @override
  String get deleteAccountConfirm => '確定要刪除帳號嗎？此動作無法復原，所有資料將永久遺失。';

  @override
  String get deleteAccountSuccess => '帳號已成功刪除';

  @override
  String get signInPromptTitle => '登入以同步';

  @override
  String get signInPromptDesc => '保存您的掃描紀錄並隨時存取。';

  @override
  String get dailyPass => '一日通行證';

  @override
  String get weeklyPass => '週通行證';

  @override
  String get monthlyPass => '月通行證';

  @override
  String get annualPass => '年度通行證';

  @override
  String get dailyPassDesc => '24小時無限使用';

  @override
  String get weeklyPassDesc => '7天無限使用';

  @override
  String get monthlyPassDesc => '30天無限使用';

  @override
  String get monthlyPassProDesc => '30天專業版權限';

  @override
  String get saveBig => '超值';

  @override
  String get popular => '熱門';

  @override
  String get autoRenew => '自動續訂';

  @override
  String get guestModeLabel => '訪客模式 (僅本機資料)';

  @override
  String get guestNameDefault => '訪客';

  @override
  String get editGuestProfile => '編輯訪客資料';

  @override
  String get displayName => '顯示名稱';

  @override
  String get enterNameHint => '輸入您的名稱';

  @override
  String get avatarChangeTip => '點擊頭像以更換';

  @override
  String get exitGuestMode => '退出訪客模式';

  @override
  String get guestIdLabel => 'ID: 訪客裝置';

  @override
  String get confirmClearHistory => '確定要清除所有歷史紀錄嗎？';

  @override
  String get fullMenu => '完整掃描菜單';

  @override
  String get guestLoginLabel => '訪客登入（訪客模式）';

  @override
  String get visitorModeTitle => '訪客模式警告';

  @override
  String get visitorModeDesc =>
      '資料僅會儲存在此裝置上。\n\n⚠️ 注意：若您刪除 App，所有資料（收藏、歷史紀錄）將永久遺失且無法恢復。';

  @override
  String get continueAsGuest => '以訪客身分繼續';

  @override
  String get lifetimeAccess => '永久通行證';

  @override
  String get lifetimeAccessDesc => '一次付清，永久使用';

  @override
  String get scanCredits10 => '10 次掃描點數';

  @override
  String get scanCredits10Desc => '10 次掃描 · 永不過期';

  @override
  String get scanCredits30 => '30 次掃描點數';

  @override
  String get scanCredits30Desc => '30 次掃描 · 永不過期';

  @override
  String get annualPassDesc => '365 天無限使用';

  @override
  String get subscriptionTab => '訂閱方案';

  @override
  String get oneTimeTab => '單次購買';

  @override
  String get weeklySubscriptionLabel => '週訂閱 · 隨時取消';

  @override
  String get monthlySubscriptionLabel => '月訂閱 · 隨時取消';

  @override
  String get annualSubscriptionLabel => '年訂閱 · 隨時取消';

  @override
  String get oneTimeForever => '一次付清 · 永不過期';

  @override
  String perWeekApprox(String price) {
    return '約 $price／週';
  }

  @override
  String get retry => '重新載入';

  @override
  String get loadFailedGeneric => '商品載入失敗';

  @override
  String get loadFailedStoreUnavailable => '無法連線到 App Store';

  @override
  String get loadFailedStoreUnavailableHint =>
      '請確認裝置已登入 Apple ID 並可連網。模擬器需要在 Xcode 啟用 StoreKit Configuration。';

  @override
  String get loadFailedNotReady => '商品尚未上架';

  @override
  String get loadFailedNotReadyHint =>
      'App Store Connect 中所有商品需「Ready to Submit」狀態，並完成稅務／銀行協議。';

  @override
  String get loadFailedPartial => '部分商品未上架';

  @override
  String get loadFailedPartialHint => '以下商品 ID 在 App Store Connect 找不到：';

  @override
  String get featureUnlimitedTitle => '拍到爽';

  @override
  String get featureUnlimitedSubtitle => '整桌菜單一次掃完';

  @override
  String get featureNoAdsTitle => '看菜不打擾';

  @override
  String get featureNoAdsSubtitle => '沒有廣告插隊';

  @override
  String get featureCurrencyTitle => '直接看本國價';

  @override
  String get featureCurrencySubtitle => '一秒換算當地幣';

  @override
  String get featureVoiceTitle => '聽菜名怎麼唸';

  @override
  String get featureVoiceSubtitle => '不會唸的字按一下';

  @override
  String get watchAdForScan => '看影片換 1 次掃描';

  @override
  String get watchAdLoading => '影片載入中…';

  @override
  String get watchAdReward => '已獲得 1 次掃描機會';

  @override
  String get watchAdNotReady => '影片還沒準備好，稍後再試';

  @override
  String trialActiveBadge(int days) {
    return '免費試用中 · 剩 $days 天';
  }

  @override
  String get trialEndedHint => '試用已結束，升級通行證即可無限掃描';

  @override
  String get guestQuotaTitle => '今日掃描額度已用完';

  @override
  String get guestQuotaMessage => '不用登入也能買，挑一個方案立刻用，或登入解鎖 7 天免費試用';

  @override
  String get guestBuyNoSignIn => '選方案購買（不用登入）';

  @override
  String get guestSignInForTrial => '登入解鎖 7 天試用';

  @override
  String get allergenHint => '過敏原提示：';

  @override
  String get tip => '小費';

  @override
  String get tipNone => '不加';

  @override
  String get tipCustom => '自訂';

  @override
  String get tipCustomDialogTitle => '自訂小費 %';

  @override
  String tipAmount(int percent) {
    return '小費 ($percent%)';
  }

  @override
  String get grandTotal => '含小費總計';

  @override
  String get tagVegetarian => '素';

  @override
  String get tagVegan => '純素';

  @override
  String get tagSeafood => '海鮮';

  @override
  String get tagMeat => '肉類';

  @override
  String get tagSpicy => '辣';

  @override
  String get tagDairy => '乳製品';

  @override
  String get tagGluten => '麩質';

  @override
  String get tagNuts => '堅果';

  @override
  String get tagEgg => '蛋';

  @override
  String get errorNotAMenu => '這張看起來不是菜單，請重新拍一張';

  @override
  String get errorImageUnclear => 'AI 看不清這張照片，請在光線好的地方再拍一次';

  @override
  String get processingScanning => '🔍  正在掃描菜單…';

  @override
  String get processingRecognizing => '🧠  正在辨識品項…';

  @override
  String get processingTranslating => '🌐  翻譯中…';

  @override
  String get processingAlmostDone => '✨  快好了！';

  @override
  String get fewItemsDetectedHint => '只辨識到少數品項——光線好一點或拍近一點會更準';

  @override
  String get rescan => '重新掃描';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get appTitle => '智能菜单翻译';

  @override
  String get myOrders => '我的订单';

  @override
  String get selectedPhotos => '已选照片';

  @override
  String get clearAll => '清除全部';

  @override
  String processPhotos(Object count) {
    return '翻译 $count 张照片';
  }

  @override
  String get newOrder => '新订单';

  @override
  String get noOrdersYet => '尚无订单';

  @override
  String get tapToAddPhotos => '点击 + 新增照片';

  @override
  String get settings => '设置';

  @override
  String get passExpiredTitle => '通行证已过期';

  @override
  String get passExpiredMessage => '您的通行证已到期。立即续订以继续使用高级功能。';

  @override
  String get renew => '立即续订';

  @override
  String get darkMode => '深色模式';

  @override
  String get clearHistory => '清除历史记录';

  @override
  String get clear => '清除';

  @override
  String get camera => '相机';

  @override
  String get gallery => '相册 (多选)';

  @override
  String get addPhotos => '新增照片';

  @override
  String processingFailed(Object error) {
    return '处理失败: $error';
  }

  @override
  String get dismiss => '关闭';

  @override
  String get analyzingMenu => '正在分析菜单...';

  @override
  String get analyzingDescription => 'AI 正在识别文字并翻译成您所选的语言';

  @override
  String get orderingTitle => '点餐';

  @override
  String reviewOrder(Object count) {
    return '查看订单 ($count)';
  }

  @override
  String get total => '总计';

  @override
  String get reviewTitle => '确认订单';

  @override
  String get confirmShow => '确认并出示';

  @override
  String get waiterCount => '数量';

  @override
  String get waiterOriginal => '原文';

  @override
  String get waiterView => '服务员模式';

  @override
  String get showStaff => '请向服务员出示此画面';

  @override
  String get doneClose => '完成 / 关闭';

  @override
  String get language => '语言';

  @override
  String get followSystem => '跟随系统';

  @override
  String get targetCurrency => '将菜单货币转换为';

  @override
  String get editItem => '编辑菜单';

  @override
  String get itemName => '品名 (翻译)';

  @override
  String get originalName => '品名 (原文)';

  @override
  String get price => '价格';

  @override
  String get delete => '删除';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get lightMode => '浅色模式';

  @override
  String get orderDetails => '订单详情';

  @override
  String get backToHome => '返回首页';

  @override
  String get errorComplexMenu => '菜单过于复杂，请尝试分开拍摄。';

  @override
  String get paywallTitle => '旅游通行证';

  @override
  String get paywallSubtitle => '走进任何餐厅，都点得到喜欢的菜';

  @override
  String get viewPrivileges => '查看会员权益';

  @override
  String get restorePurchases => '恢复购买';

  @override
  String get autoRenewable => '自动续订，随时取消';

  @override
  String get mostPopular => '最受欢迎';

  @override
  String get bestValue => '超值首选';

  @override
  String get boosterPack => '加速包';

  @override
  String extraScans(Object count) {
    return '$count 次额外扫描';
  }

  @override
  String get dailyScans => '每日扫描';

  @override
  String get unlimited => '无限';

  @override
  String get ads => '广告';

  @override
  String get noAds => '无广告';

  @override
  String get speed => '速度';

  @override
  String get standard => '标准';

  @override
  String get priority => '优先';

  @override
  String get features => '功能';

  @override
  String get basic => '基础';

  @override
  String get allUnlocked => '全部解锁';

  @override
  String get free => '免费';

  @override
  String get pass => '通行证';

  @override
  String get welcomePro => '欢迎使用旅游通行证！✈️';

  @override
  String get restoreSent => '恢复请求已发送';

  @override
  String get pointsExhaustedTitle => '今日免费次数已用完';

  @override
  String get pointsExhaustedMessage => '您今天的免费扫描已用完。升级通行证即可无限畅用！';

  @override
  String get getImmediately => '立即升级';

  @override
  String get featureLocked => '功能已锁定';

  @override
  String get unlockGlobalFeatures => '升级通行证解锁语音与汇率功能！';

  @override
  String get unlock => '解锁';

  @override
  String get whyUpgrade => '为什么升级？';

  @override
  String get currencyConverter => '汇率换算';

  @override
  String get voicePronunciation => '语音朗读';

  @override
  String get manageSubscription => '管理订阅';

  @override
  String get signInGoogle => '使用 Google 登录';

  @override
  String get signInApple => '使用 Apple 登录';

  @override
  String get signOut => '登出';

  @override
  String get processingComplete => '处理完成';

  @override
  String get profile => '个人页面';

  @override
  String get yourOrder => '您的点餐';

  @override
  String get undo => '复原';

  @override
  String get itemDeleted => '已删除项目';

  @override
  String get deleteConfirm => '删除此纪录？';

  @override
  String get deleteIrreversible => '此动作无法复原。';

  @override
  String get deleteRecord => '删除纪录';

  @override
  String get scanLimitFree => '每日限 1 次';

  @override
  String get scanLimitPro => '无限次畅用';

  @override
  String get adSupported => '含广告';

  @override
  String get noAdsDetailed => '完全无广告';

  @override
  String get menuSaveFeature => '完整菜单保存';

  @override
  String get currencyFeature => '实时汇率换算';

  @override
  String get voiceFeature => 'AI 语音朗读';

  @override
  String get lockedStatus => '未解锁';

  @override
  String get unlockedStatus => '已解锁';

  @override
  String get welcomeTitle => '欢迎使用 CamMenu';

  @override
  String get welcomeSlogan => '看不懂菜单？让 AI 为你点餐。';

  @override
  String get termsDisclaimer => '登录即代表同意服务条款与隐私政策。';

  @override
  String get tutorialScanTitle => '随拍即翻';

  @override
  String get tutorialScanDesc => '对准任何语言的菜单拍照，AI 瞬间识别。';

  @override
  String get tutorialTranslateTitle => '懂菜，更懂你';

  @override
  String get tutorialTranslateDesc => '不只是翻译，还能告诉你食材与过敏原。';

  @override
  String get tutorialHistoryTitle => '智慧点餐纪录';

  @override
  String get tutorialHistoryDesc => '自动计算总金额，并将你的美食足迹存入云端。';

  @override
  String get paywallTitleOnboarding => '出国前，先准备好';

  @override
  String get paywallSubtitleOnboarding => '7 天免费试用 · 到期前可取消';

  @override
  String get startFreeTrial => '开始免费试用';

  @override
  String get freeTrialBadge => '7 天免费试用';

  @override
  String cancelAnytime(Object price) {
    return '之后每周 $price，随时可取消。';
  }

  @override
  String get skip => '跳过';

  @override
  String get getStarted => '开始使用';

  @override
  String get privacyPolicy => '隐私权政策';

  @override
  String get termsOfUse => '使用条款';

  @override
  String get deleteAccount => '删除账号';

  @override
  String get deleteAccountConfirm => '确定要删除账号吗？此动作无法复原，所有资料将永久遗失。';

  @override
  String get deleteAccountSuccess => '账号已成功删除';

  @override
  String get signInPromptTitle => '登录以同步';

  @override
  String get signInPromptDesc => '保存您的扫描纪录并随时存取。';

  @override
  String get dailyPass => '一日通行证';

  @override
  String get weeklyPass => '周通行证';

  @override
  String get monthlyPass => '月通行证';

  @override
  String get annualPass => '年度通行证';

  @override
  String get dailyPassDesc => '24小时无限使用';

  @override
  String get weeklyPassDesc => '7天无限使用';

  @override
  String get monthlyPassDesc => '30天无限使用';

  @override
  String get monthlyPassProDesc => '30天专业版权限';

  @override
  String get saveBig => '超值';

  @override
  String get popular => '热门';

  @override
  String get autoRenew => '自动续订';

  @override
  String get guestModeLabel => '访客模式 (仅本机资料)';

  @override
  String get guestNameDefault => '访客';

  @override
  String get editGuestProfile => '编辑访客资料';

  @override
  String get displayName => '显示名称';

  @override
  String get enterNameHint => '输入您的名称';

  @override
  String get avatarChangeTip => '点击头像以更换';

  @override
  String get exitGuestMode => '退出访客模式';

  @override
  String get guestIdLabel => 'ID: 访客设备';

  @override
  String get confirmClearHistory => '确定要清除所有历史紀录吗？';

  @override
  String get fullMenu => '完整菜单扫描';

  @override
  String get guestLoginLabel => '访客登录（访客模式）';

  @override
  String get visitorModeTitle => '访客模式警告';

  @override
  String get visitorModeDesc =>
      '数据仅会存储在此设备上。\n\n⚠️ 注意：若您删除 App，所有数据（收藏、历史紀录）将永久丢失且无法恢復。';

  @override
  String get continueAsGuest => '以访客身份继续';

  @override
  String get lifetimeAccess => '永久通行证';

  @override
  String get lifetimeAccessDesc => '一次付清，永久使用';

  @override
  String get scanCredits10 => '10 次扫描点数';

  @override
  String get scanCredits10Desc => '10 次扫描 · 永不过期';

  @override
  String get scanCredits30 => '30 次扫描点数';

  @override
  String get scanCredits30Desc => '30 次扫描 · 永不过期';

  @override
  String get annualPassDesc => '365 天无限使用';

  @override
  String get subscriptionTab => '订阅方案';

  @override
  String get oneTimeTab => '单次购买';

  @override
  String get weeklySubscriptionLabel => '周订阅 · 随时取消';

  @override
  String get monthlySubscriptionLabel => '月订阅 · 随时取消';

  @override
  String get annualSubscriptionLabel => '年订阅 · 随时取消';

  @override
  String get oneTimeForever => '一次付清 · 永不过期';

  @override
  String perWeekApprox(String price) {
    return '约 $price／周';
  }

  @override
  String get retry => '重新加载';

  @override
  String get loadFailedGeneric => '商品加载失败';

  @override
  String get loadFailedStoreUnavailable => '无法连接到 App Store';

  @override
  String get loadFailedStoreUnavailableHint =>
      '请确认设备已登录 Apple ID 并可连网。模拟器需要在 Xcode 启用 StoreKit Configuration。';

  @override
  String get loadFailedNotReady => '商品尚未上架';

  @override
  String get loadFailedNotReadyHint =>
      'App Store Connect 中所有商品需「Ready to Submit」状态，并完成税务／银行协议。';

  @override
  String get loadFailedPartial => '部分商品未上架';

  @override
  String get loadFailedPartialHint => '以下商品 ID 在 App Store Connect 找不到：';

  @override
  String get featureUnlimitedTitle => '拍到爽';

  @override
  String get featureUnlimitedSubtitle => '整桌菜单一次扫完';

  @override
  String get featureNoAdsTitle => '看菜不打扰';

  @override
  String get featureNoAdsSubtitle => '没有广告插队';

  @override
  String get featureCurrencyTitle => '直接看本国价';

  @override
  String get featureCurrencySubtitle => '一秒换算当地币';

  @override
  String get featureVoiceTitle => '听菜名怎么念';

  @override
  String get featureVoiceSubtitle => '不会念的字按一下';

  @override
  String get watchAdForScan => '看视频换 1 次扫描';

  @override
  String get watchAdLoading => '视频加载中…';

  @override
  String get watchAdReward => '已获得 1 次扫描机会';

  @override
  String get watchAdNotReady => '视频还没准备好，稍后再试';

  @override
  String trialActiveBadge(int days) {
    return '免费试用中 · 剩 $days 天';
  }

  @override
  String get trialEndedHint => '试用已结束，升级通行证即可无限扫描';

  @override
  String get guestQuotaTitle => '今日扫描额度已用完';

  @override
  String get guestQuotaMessage => '不用登录也能买，挑一个方案立刻用，或登录解锁 7 天免费试用';

  @override
  String get guestBuyNoSignIn => '选方案购买（不用登录）';

  @override
  String get guestSignInForTrial => '登录解锁 7 天试用';

  @override
  String get allergenHint => '过敏原提示：';

  @override
  String get tip => '小费';

  @override
  String get tipNone => '不加';

  @override
  String get tipCustom => '自定义';

  @override
  String get tipCustomDialogTitle => '自定义小费 %';

  @override
  String tipAmount(int percent) {
    return '小费 ($percent%)';
  }

  @override
  String get grandTotal => '含小费总计';

  @override
  String get tagVegetarian => '素';

  @override
  String get tagVegan => '纯素';

  @override
  String get tagSeafood => '海鲜';

  @override
  String get tagMeat => '肉类';

  @override
  String get tagSpicy => '辣';

  @override
  String get tagDairy => '乳制品';

  @override
  String get tagGluten => '麸质';

  @override
  String get tagNuts => '坚果';

  @override
  String get tagEgg => '蛋';

  @override
  String get errorNotAMenu => '这张看起来不是菜单，请重新拍一张';

  @override
  String get errorImageUnclear => 'AI 看不清这张照片，请在光线好的地方再拍一次';

  @override
  String get processingScanning => '🔍  正在扫描菜单…';

  @override
  String get processingRecognizing => '🧠  正在识别品项…';

  @override
  String get processingTranslating => '🌐  翻译中…';

  @override
  String get processingAlmostDone => '✨  快好了！';

  @override
  String get fewItemsDetectedHint => '只识别到少数品项——光线好一点或拍近一点会更准';

  @override
  String get rescan => '重新扫描';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => '智能菜單翻譯';

  @override
  String get myOrders => '我的訂單';

  @override
  String get selectedPhotos => '已選照片';

  @override
  String get clearAll => '清除全部';

  @override
  String processPhotos(Object count) {
    return '翻譯 $count 張照片';
  }

  @override
  String get newOrder => '新訂單';

  @override
  String get noOrdersYet => '尚無訂單';

  @override
  String get tapToAddPhotos => '點擊 + 新增照片';

  @override
  String get settings => '設定';

  @override
  String get passExpiredTitle => '通行證已過期';

  @override
  String get passExpiredMessage => '您的通行證已到期。立即續訂以繼續使用高級功能。';

  @override
  String get renew => '立即續訂';

  @override
  String get darkMode => '深色模式';

  @override
  String get clearHistory => '清除歷史紀錄';

  @override
  String get clear => '清除';

  @override
  String get camera => '相機';

  @override
  String get gallery => '相簿 (多選)';

  @override
  String get addPhotos => '新增照片';

  @override
  String processingFailed(Object error) {
    return '處理失敗: $error';
  }

  @override
  String get dismiss => '關閉';

  @override
  String get analyzingMenu => '正在分析菜單...';

  @override
  String get analyzingDescription => 'AI 正在識別文字並翻譯成您所選的語言';

  @override
  String get orderingTitle => '點餐';

  @override
  String reviewOrder(Object count) {
    return '查看訂單 ($count)';
  }

  @override
  String get total => '總計';

  @override
  String get reviewTitle => '確認訂單';

  @override
  String get confirmShow => '確認並出示';

  @override
  String get waiterCount => '數量';

  @override
  String get waiterOriginal => '原文';

  @override
  String get waiterView => '服務員模式';

  @override
  String get showStaff => '請向服務員出示此畫面';

  @override
  String get doneClose => '完成 / 關閉';

  @override
  String get language => '語言';

  @override
  String get followSystem => '跟隨系統';

  @override
  String get targetCurrency => '將菜單貨幣轉換為';

  @override
  String get editItem => '編輯菜單';

  @override
  String get itemName => '品名 (翻譯)';

  @override
  String get originalName => '品名 (原文)';

  @override
  String get price => '價格';

  @override
  String get delete => '刪除';

  @override
  String get cancel => '取消';

  @override
  String get save => '儲存';

  @override
  String get lightMode => '淺色模式';

  @override
  String get orderDetails => '訂單詳情';

  @override
  String get backToHome => '返回首頁';

  @override
  String get errorComplexMenu => '菜單過於複雜，請嘗試分開拍攝。';

  @override
  String get paywallTitle => '旅遊通行證';

  @override
  String get paywallSubtitle => '走進任何餐廳，都點得到喜歡的菜';

  @override
  String get viewPrivileges => '查看會員權益';

  @override
  String get restorePurchases => '恢復購買';

  @override
  String get autoRenewable => '自動續訂，隨時取消';

  @override
  String get mostPopular => '最受歡迎';

  @override
  String get bestValue => '超值首選';

  @override
  String get boosterPack => '加速包';

  @override
  String extraScans(Object count) {
    return '$count 次額外掃描';
  }

  @override
  String get dailyScans => '每日掃描';

  @override
  String get unlimited => '無限';

  @override
  String get ads => '廣告';

  @override
  String get noAds => '無廣告';

  @override
  String get speed => '速度';

  @override
  String get standard => '標準';

  @override
  String get priority => '優先';

  @override
  String get features => '功能';

  @override
  String get basic => '基礎';

  @override
  String get allUnlocked => '全部解鎖';

  @override
  String get free => '免費';

  @override
  String get pass => '通行證';

  @override
  String get welcomePro => '歡迎使用旅遊通行證！✈️';

  @override
  String get restoreSent => '恢復請求已發送';

  @override
  String get pointsExhaustedTitle => '今日免費次數已用完';

  @override
  String get pointsExhaustedMessage => '您今天的免費掃描已用完。升級通行證即可無限暢用！';

  @override
  String get getImmediately => '立即升級';

  @override
  String get featureLocked => '功能已鎖定';

  @override
  String get unlockGlobalFeatures => '升級通行證解鎖語音與匯率功能！';

  @override
  String get unlock => '解鎖';

  @override
  String get whyUpgrade => '為什麼升級？';

  @override
  String get currencyConverter => '匯率換算';

  @override
  String get voicePronunciation => '語音朗讀';

  @override
  String get manageSubscription => '管理訂閱';

  @override
  String get signInGoogle => '使用 Google 登入';

  @override
  String get signInApple => '使用 Apple 登入';

  @override
  String get signOut => '登出';

  @override
  String get processingComplete => '處理完成';

  @override
  String get profile => '個人頁面';

  @override
  String get yourOrder => '您的點餐';

  @override
  String get undo => '復原';

  @override
  String get itemDeleted => '已刪除項目';

  @override
  String get deleteConfirm => '刪除此紀錄？';

  @override
  String get deleteIrreversible => '此動作無法復原。';

  @override
  String get deleteRecord => '刪除紀錄';

  @override
  String get scanLimitFree => '每日限 1 次';

  @override
  String get scanLimitPro => '無限次暢用';

  @override
  String get adSupported => '含廣告';

  @override
  String get noAdsDetailed => '完全無廣告';

  @override
  String get menuSaveFeature => '完整菜單保存';

  @override
  String get currencyFeature => '實時匯率換算';

  @override
  String get voiceFeature => 'AI 語音朗讀';

  @override
  String get lockedStatus => '未解鎖';

  @override
  String get unlockedStatus => '已解鎖';

  @override
  String get welcomeTitle => '歡迎使用 CamMenu';

  @override
  String get welcomeSlogan => '看不懂菜單？讓 AI 為你點餐。';

  @override
  String get termsDisclaimer => '登入即代表同意服務條款與隱私政策。';

  @override
  String get tutorialScanTitle => '隨拍即翻';

  @override
  String get tutorialScanDesc => '對準任何語言的菜單拍照，AI 瞬間識別。';

  @override
  String get tutorialTranslateTitle => '懂菜，更懂你';

  @override
  String get tutorialTranslateDesc => '不只是翻譯，還能告訴你食材與過敏原。';

  @override
  String get tutorialHistoryTitle => '智慧點餐紀錄';

  @override
  String get tutorialHistoryDesc => '自動計算總金額，並將你的美食足跡存入雲端。';

  @override
  String get paywallTitleOnboarding => '出國前，先準備好';

  @override
  String get paywallSubtitleOnboarding => '7 天免費試用 · 到期前可取消';

  @override
  String get startFreeTrial => '開始免費試用';

  @override
  String get freeTrialBadge => '7 天免費試用';

  @override
  String cancelAnytime(Object price) {
    return '之後每週 $price，隨時可取消。';
  }

  @override
  String get skip => '跳過';

  @override
  String get getStarted => '開始使用';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get termsOfUse => '使用條款';

  @override
  String get deleteAccount => '刪除帳號';

  @override
  String get deleteAccountConfirm => '確定要刪除帳號嗎？此動作無法復原，所有資料將永久遺失。';

  @override
  String get deleteAccountSuccess => '帳號已成功刪除';

  @override
  String get signInPromptTitle => '登入以同步';

  @override
  String get signInPromptDesc => '保存您的掃描紀錄並隨時存取。';

  @override
  String get dailyPass => '一日通行證';

  @override
  String get weeklyPass => '週通行證';

  @override
  String get monthlyPass => '月通行證';

  @override
  String get annualPass => '年度通行證';

  @override
  String get dailyPassDesc => '24小時無限使用';

  @override
  String get weeklyPassDesc => '7天無限使用';

  @override
  String get monthlyPassDesc => '30天無限使用';

  @override
  String get monthlyPassProDesc => '30天專業版權限';

  @override
  String get saveBig => '超值';

  @override
  String get popular => '熱門';

  @override
  String get autoRenew => '自動續訂';

  @override
  String get guestModeLabel => '訪客模式 (僅本機資料)';

  @override
  String get guestNameDefault => '訪客';

  @override
  String get editGuestProfile => '編輯訪客資料';

  @override
  String get displayName => '顯示名稱';

  @override
  String get enterNameHint => '輸入您的名稱';

  @override
  String get avatarChangeTip => '點擊頭像以更換';

  @override
  String get exitGuestMode => '退出訪客模式';

  @override
  String get guestIdLabel => 'ID: 訪客裝置';

  @override
  String get confirmClearHistory => '確定要清除所有歷史紀錄嗎？';

  @override
  String get fullMenu => '完整菜單掃描';

  @override
  String get guestLoginLabel => '訪客登入（訪客模式）';

  @override
  String get visitorModeTitle => '訪客模式警告';

  @override
  String get visitorModeDesc =>
      '資料僅會儲存在此裝置上。\n\n⚠️ 注意：若您刪除 App，所有資料（收藏、歷史紀錄）將永久遺失且無法恢復。';

  @override
  String get continueAsGuest => '以訪客身分繼續';

  @override
  String get lifetimeAccess => '永久通行證';

  @override
  String get lifetimeAccessDesc => '一次付清，永久使用';

  @override
  String get scanCredits10 => '10 次掃描點數';

  @override
  String get scanCredits10Desc => '10 次掃描 · 永不過期';

  @override
  String get scanCredits30 => '30 次掃描點數';

  @override
  String get scanCredits30Desc => '30 次掃描 · 永不過期';

  @override
  String get annualPassDesc => '365 天無限使用';

  @override
  String get subscriptionTab => '訂閱方案';

  @override
  String get oneTimeTab => '單次購買';

  @override
  String get weeklySubscriptionLabel => '週訂閱 · 隨時取消';

  @override
  String get monthlySubscriptionLabel => '月訂閱 · 隨時取消';

  @override
  String get annualSubscriptionLabel => '年訂閱 · 隨時取消';

  @override
  String get oneTimeForever => '一次付清 · 永不過期';

  @override
  String perWeekApprox(String price) {
    return '約 $price／週';
  }

  @override
  String get retry => '重新載入';

  @override
  String get loadFailedGeneric => '商品載入失敗';

  @override
  String get loadFailedStoreUnavailable => '無法連線到 App Store';

  @override
  String get loadFailedStoreUnavailableHint =>
      '請確認裝置已登入 Apple ID 並可連網。模擬器需要在 Xcode 啟用 StoreKit Configuration。';

  @override
  String get loadFailedNotReady => '商品尚未上架';

  @override
  String get loadFailedNotReadyHint =>
      'App Store Connect 中所有商品需「Ready to Submit」狀態，並完成稅務／銀行協議。';

  @override
  String get loadFailedPartial => '部分商品未上架';

  @override
  String get loadFailedPartialHint => '以下商品 ID 在 App Store Connect 找不到：';

  @override
  String get featureUnlimitedTitle => '拍到爽';

  @override
  String get featureUnlimitedSubtitle => '整桌菜單一次掃完';

  @override
  String get featureNoAdsTitle => '看菜不打擾';

  @override
  String get featureNoAdsSubtitle => '沒有廣告插隊';

  @override
  String get featureCurrencyTitle => '直接看本國價';

  @override
  String get featureCurrencySubtitle => '一秒換算當地幣';

  @override
  String get featureVoiceTitle => '聽菜名怎麼唸';

  @override
  String get featureVoiceSubtitle => '不會唸的字按一下';

  @override
  String get watchAdForScan => '看影片換 1 次掃描';

  @override
  String get watchAdLoading => '影片載入中…';

  @override
  String get watchAdReward => '已獲得 1 次掃描機會';

  @override
  String get watchAdNotReady => '影片還沒準備好，稍後再試';

  @override
  String trialActiveBadge(int days) {
    return '免費試用中 · 剩 $days 天';
  }

  @override
  String get trialEndedHint => '試用已結束，升級通行證即可無限掃描';

  @override
  String get guestQuotaTitle => '今日掃描額度已用完';

  @override
  String get guestQuotaMessage => '不用登入也能買，挑一個方案立刻用，或登入解鎖 7 天免費試用';

  @override
  String get guestBuyNoSignIn => '選方案購買（不用登入）';

  @override
  String get guestSignInForTrial => '登入解鎖 7 天試用';

  @override
  String get allergenHint => '過敏原提示：';

  @override
  String get tip => '小費';

  @override
  String get tipNone => '不加';

  @override
  String get tipCustom => '自訂';

  @override
  String get tipCustomDialogTitle => '自訂小費 %';

  @override
  String tipAmount(int percent) {
    return '小費 ($percent%)';
  }

  @override
  String get grandTotal => '含小費總計';

  @override
  String get tagVegetarian => '素';

  @override
  String get tagVegan => '純素';

  @override
  String get tagSeafood => '海鮮';

  @override
  String get tagMeat => '肉類';

  @override
  String get tagSpicy => '辣';

  @override
  String get tagDairy => '乳製品';

  @override
  String get tagGluten => '麩質';

  @override
  String get tagNuts => '堅果';

  @override
  String get tagEgg => '蛋';

  @override
  String get errorNotAMenu => '這張看起來不是菜單，請重新拍一張';

  @override
  String get errorImageUnclear => 'AI 看不清這張照片，請在光線好的地方再拍一次';

  @override
  String get processingScanning => '🔍  正在掃描菜單…';

  @override
  String get processingRecognizing => '🧠  正在辨識品項…';

  @override
  String get processingTranslating => '🌐  翻譯中…';

  @override
  String get processingAlmostDone => '✨  快好了！';

  @override
  String get fewItemsDetectedHint => '只辨識到少數品項——光線好一點或拍近一點會更準';

  @override
  String get rescan => '重新掃描';
}
