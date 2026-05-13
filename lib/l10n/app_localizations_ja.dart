// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'メニュー翻訳AR';

  @override
  String get myOrders => '注文履歴';

  @override
  String get selectedPhotos => '選択された写真';

  @override
  String get clearAll => 'すべてクリア';

  @override
  String processPhotos(Object count) {
    return '$count 枚を翻訳';
  }

  @override
  String get newOrder => '新規注文';

  @override
  String get noOrdersYet => '履歴はありません';

  @override
  String get tapToAddPhotos => '+ をタップして写真を追加';

  @override
  String get settings => '設定';

  @override
  String get passExpiredTitle => 'パスの有効期限切れ';

  @override
  String get passExpiredMessage => 'パスの有効期限が切れました。プレミアム機能を引き続き使用するには更新してください。';

  @override
  String get renew => '更新する';

  @override
  String get darkMode => 'ダークモード';

  @override
  String get clearHistory => '履歴を消去';

  @override
  String get clear => '消去';

  @override
  String get camera => 'カメラ';

  @override
  String get gallery => 'アルバム (複数選択)';

  @override
  String get addPhotos => '写真を追加';

  @override
  String processingFailed(Object error) {
    return 'エラー: $error';
  }

  @override
  String get dismiss => '閉じる';

  @override
  String get analyzingMenu => '解析中...';

  @override
  String get analyzingDescription => 'AIが文字を読み取り、選択した言語に翻訳しています';

  @override
  String get orderingTitle => '注文';

  @override
  String reviewOrder(Object count) {
    return '注文確認 ($count)';
  }

  @override
  String get total => '合計';

  @override
  String get reviewTitle => '注文確認';

  @override
  String get confirmShow => '確定して表示';

  @override
  String get waiterCount => '数量';

  @override
  String get waiterOriginal => '品名';

  @override
  String get waiterView => '店員向け画面';

  @override
  String get showStaff => 'この画面を店員に見せてください';

  @override
  String get doneClose => '完了 / 閉じる';

  @override
  String get language => '言語';

  @override
  String get followSystem => '端末の設定に合わせる';

  @override
  String get targetCurrency => 'メニュー通貨を換算';

  @override
  String get editItem => 'メニュー編集';

  @override
  String get itemName => '品名 (翻訳)';

  @override
  String get originalName => '品名 (原文)';

  @override
  String get price => '価格';

  @override
  String get delete => '削除';

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String get lightMode => 'ライトモード';

  @override
  String get orderDetails => '注文詳細';

  @override
  String get backToHome => 'ホームに戻る';

  @override
  String get errorComplexMenu => 'メニューが複雑です。複数の写真に分けてみてください。';

  @override
  String get paywallTitle => 'トラベルパス';

  @override
  String get paywallSubtitle => 'どんなレストランでも、好きなものが頼める';

  @override
  String get viewPrivileges => '特典を見る';

  @override
  String get restorePurchases => '購入を復元';

  @override
  String get autoRenewable => '自動更新。いつでもキャンセル可能';

  @override
  String get mostPopular => '一番人気';

  @override
  String get bestValue => 'ベストバリュー';

  @override
  String get boosterPack => 'ブースターパック';

  @override
  String extraScans(Object count) {
    return '$count 回の追加スキャン';
  }

  @override
  String get dailyScans => '毎日のスキャン';

  @override
  String get unlimited => '無制限';

  @override
  String get ads => '広告';

  @override
  String get noAds => '広告なし';

  @override
  String get speed => '速度';

  @override
  String get standard => '標準';

  @override
  String get priority => '優先';

  @override
  String get features => '機能';

  @override
  String get basic => '基本';

  @override
  String get allUnlocked => 'すべてロック解除';

  @override
  String get free => '無料';

  @override
  String get pass => 'パス';

  @override
  String get welcomePro => 'トラベルパスへようこそ！✈️';

  @override
  String get restoreSent => '復元リクエスト送信';

  @override
  String get pointsExhaustedTitle => 'ポイント切れ';

  @override
  String get pointsExhaustedMessage => 'パスまたはポイントパックをアップグレードしてください';

  @override
  String get getImmediately => '今すぐ入手';

  @override
  String get featureLocked => '機能ロック';

  @override
  String get unlockGlobalFeatures => 'トラベルパスで音声と通貨変換をロック解除！';

  @override
  String get unlock => 'ロック解除';

  @override
  String get whyUpgrade => 'アップグレードする理由';

  @override
  String get currencyConverter => '通貨換算';

  @override
  String get voicePronunciation => '発音ガイド';

  @override
  String get manageSubscription => 'サブスクリプション管理';

  @override
  String get signInGoogle => 'Googleでログイン';

  @override
  String get signInApple => 'Appleでログイン';

  @override
  String get signOut => 'ログアウト';

  @override
  String get processingComplete => '処理完了';

  @override
  String get profile => 'プロフィール';

  @override
  String get yourOrder => '注文内容';

  @override
  String get undo => '元に戻す';

  @override
  String get itemDeleted => '削除しました';

  @override
  String get deleteConfirm => 'この記録を削除しますか？';

  @override
  String get deleteIrreversible => 'この操作は取り消せません。';

  @override
  String get deleteRecord => '記録を削除';

  @override
  String get scanLimitFree => '1日1回スキャン';

  @override
  String get scanLimitPro => '無制限';

  @override
  String get adSupported => '広告あり';

  @override
  String get noAdsDetailed => '広告なし';

  @override
  String get menuSaveFeature => 'メニュー保存';

  @override
  String get currencyFeature => '通貨換算';

  @override
  String get voiceFeature => 'AI読み上げ';

  @override
  String get lockedStatus => 'ロック中';

  @override
  String get unlockedStatus => 'ロック解除済';

  @override
  String get welcomeTitle => 'CamMenuへようこそ';

  @override
  String get welcomeSlogan => 'AIでメニューを瞬時に翻訳';

  @override
  String get termsDisclaimer => 'ログインすることで、利用規約とプライバシーポリシーに同意したものとみなされます。';

  @override
  String get tutorialScanTitle => '撮るだけ翻訳';

  @override
  String get tutorialScanDesc => 'あらゆる言語のメニューにカメラを向けるだけで、AIが瞬時に識別します。';

  @override
  String get tutorialTranslateTitle => '料理を知る';

  @override
  String get tutorialTranslateDesc => '翻訳だけでなく、食材やアレルギー情報もわかります。';

  @override
  String get tutorialHistoryTitle => '注文履歴';

  @override
  String get tutorialHistoryDesc => '合計金額を自動計算し、食事の記録をクラウドに保存します。';

  @override
  String get paywallTitleOnboarding => '旅立つ前に、準備を';

  @override
  String get paywallSubtitleOnboarding => '7日間無料 · いつでも解約可';

  @override
  String get startFreeTrial => '無料トライアルを開始';

  @override
  String get freeTrialBadge => '7日間無料';

  @override
  String cancelAnytime(Object price) {
    return 'その後は週 $price。いつでもキャンセル可能。';
  }

  @override
  String get skip => 'スキップ';

  @override
  String get getStarted => 'はじめる';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get termsOfUse => '利用規約';

  @override
  String get deleteAccount => 'アカウント削除';

  @override
  String get deleteAccountConfirm =>
      '本当にアカウントを削除しますか？この操作は取り消せず、すべてのデータが永久に失われます。';

  @override
  String get deleteAccountSuccess => 'アカウントを削除しました。';

  @override
  String get signInPromptTitle => 'ログインして同期';

  @override
  String get signInPromptDesc => 'スキャン記録を保存し、どこからでもアクセスできます。';

  @override
  String get dailyPass => '1日パス';

  @override
  String get weeklyPass => '週間パス';

  @override
  String get monthlyPass => '月間パス';

  @override
  String get annualPass => '年間パス';

  @override
  String get dailyPassDesc => '24時間アクセス';

  @override
  String get weeklyPassDesc => '7日間アクセス';

  @override
  String get monthlyPassDesc => '30日間アクセス';

  @override
  String get monthlyPassProDesc => '30日間プロアクセス';

  @override
  String get saveBig => 'お得';

  @override
  String get popular => '人気';

  @override
  String get autoRenew => '自動更新';

  @override
  String get guestModeLabel => 'ゲストモード (ローカルデータのみ)';

  @override
  String get guestNameDefault => 'ゲスト';

  @override
  String get editGuestProfile => 'ゲスト情報を編集';

  @override
  String get displayName => '表示名';

  @override
  String get enterNameHint => '名前を入力';

  @override
  String get avatarChangeTip => 'アイコンをタップして変更';

  @override
  String get exitGuestMode => 'ゲストモードを終了';

  @override
  String get guestIdLabel => 'ID: ゲスト端末';

  @override
  String get confirmClearHistory => '履歴をすべて削除してもよろしいですか？';

  @override
  String get fullMenu => 'フルメニュースキャン';

  @override
  String get guestLoginLabel => 'ゲストログイン（訪問者モード）';

  @override
  String get visitorModeTitle => '訪問者モードの警告';

  @override
  String get visitorModeDesc =>
      'データはこの端末のみに保存されます。\n\n⚠️ 注意：Appを削除すると、すべてのデータ（お気に入り、履歴）が永久に失われ、復元できません。';

  @override
  String get continueAsGuest => 'ゲストとして続ける';

  @override
  String get lifetimeAccess => '永久アクセス';

  @override
  String get lifetimeAccessDesc => '一度購入で永久に使える';

  @override
  String get scanCredits10 => '10回スキャンクレジット';

  @override
  String get scanCredits10Desc => '10回スキャン · 有効期限なし';

  @override
  String get scanCredits30 => '30回スキャンクレジット';

  @override
  String get scanCredits30Desc => '30回スキャン · 有効期限なし';

  @override
  String get annualPassDesc => '365日間無制限アクセス';

  @override
  String get subscriptionTab => 'サブスク';

  @override
  String get oneTimeTab => '買い切り';

  @override
  String get weeklySubscriptionLabel => '週間サブスク · いつでも解約';

  @override
  String get monthlySubscriptionLabel => '月額サブスク · いつでも解約';

  @override
  String get annualSubscriptionLabel => '年間サブスク · いつでも解約';

  @override
  String get oneTimeForever => '一回購入 · 有効期限なし';

  @override
  String perWeekApprox(String price) {
    return '約 $price／週';
  }

  @override
  String get retry => '再読み込み';

  @override
  String get loadFailedGeneric => '商品の読み込みに失敗しました';

  @override
  String get loadFailedStoreUnavailable => 'App Storeに接続できません';

  @override
  String get loadFailedStoreUnavailableHint =>
      'デバイスがApple IDにサインインし、インターネットに接続されているか確認してください。シミュレータではXcodeでStoreKit Configurationを有効にする必要があります。';

  @override
  String get loadFailedNotReady => '商品はまだ販売されていません';

  @override
  String get loadFailedNotReadyHint =>
      'App Store Connectで全商品が「Ready to Submit」状態になり、有料App契約が完了している必要があります。';

  @override
  String get loadFailedPartial => '一部の商品が販売されていません';

  @override
  String get loadFailedPartialHint => '以下の商品IDがApp Store Connectで見つかりません：';

  @override
  String get featureUnlimitedTitle => '撮り放題';

  @override
  String get featureUnlimitedSubtitle => 'メニュー全部を一気に';

  @override
  String get featureNoAdsTitle => '邪魔されない';

  @override
  String get featureNoAdsSubtitle => '広告が出ない';

  @override
  String get featureCurrencyTitle => '自国通貨で見る';

  @override
  String get featureCurrencySubtitle => '瞬時に換算';

  @override
  String get featureVoiceTitle => '読み方を聞く';

  @override
  String get featureVoiceSubtitle => '読めない字をタップ';

  @override
  String get watchAdForScan => '動画を見て1回スキャン';

  @override
  String get watchAdLoading => '動画を読み込み中…';

  @override
  String get watchAdReward => 'スキャン1回を獲得しました';

  @override
  String get watchAdNotReady => '動画の準備が整っていません。しばらく後にお試しください';

  @override
  String trialActiveBadge(int days) {
    return '無料お試し中 · 残り$days日';
  }

  @override
  String get trialEndedHint => 'お試し期間が終了しました。アップグレードで無制限スキャン';

  @override
  String get guestQuotaTitle => '今日のスキャン回数を使い切りました';

  @override
  String get guestQuotaMessage => 'ログインなしでも購入できます。プランを選ぶか、ログインで7日間無料体験';

  @override
  String get guestBuyNoSignIn => 'プランを選んで購入（ログイン不要）';

  @override
  String get guestSignInForTrial => 'ログインして7日間お試し';

  @override
  String get allergenHint => 'アレルゲン：';

  @override
  String get tip => 'チップ';

  @override
  String get tipNone => 'なし';

  @override
  String get tipCustom => 'カスタム';

  @override
  String get tipCustomDialogTitle => 'カスタムチップ %';

  @override
  String tipAmount(int percent) {
    return 'チップ ($percent%)';
  }

  @override
  String get grandTotal => '合計（チップ込み）';

  @override
  String get tagVegetarian => 'ベジ';

  @override
  String get tagVegan => 'ヴィーガン';

  @override
  String get tagSeafood => '魚介';

  @override
  String get tagMeat => '肉';

  @override
  String get tagSpicy => '辛い';

  @override
  String get tagDairy => '乳製品';

  @override
  String get tagGluten => 'グルテン';

  @override
  String get tagNuts => 'ナッツ';

  @override
  String get tagEgg => '卵';

  @override
  String get errorNotAMenu => 'メニューではないようです。もう一度撮影してください';

  @override
  String get errorImageUnclear => '画像が不鮮明です。明るい場所で撮り直してください';

  @override
  String get processingScanning => '🔍  メニューをスキャン中…';

  @override
  String get processingRecognizing => '🧠  項目を認識中…';

  @override
  String get processingTranslating => '🌐  翻訳中…';

  @override
  String get processingAlmostDone => '✨  もうすぐ完了！';

  @override
  String get fewItemsDetectedHint => '認識された項目が少ないです — 明るい場所で近づいて撮ると改善します';

  @override
  String get rescan => '再スキャン';
}
